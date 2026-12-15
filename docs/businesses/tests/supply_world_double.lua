-- G6 supply contracts test double: the world, Core3 globals and the module loader shared by the
-- consistency test (supply_contracts_consistency_test.lua, runs against v1 and v2) and the v2 unit test
-- (supply_contracts_test.lua). See the consistency test header for what the doubles model.
--
--   local T = dofile(".../supply_world_double.lua")(modulesDir)

return function(dir)
local T = {}
dir = dir:gsub("/$", "") .. "/"
local MELON = "object/tangible/food/foraged/foraged_fruit_s1.iff"
local LEDGER_ID = "0123456789abcdef"

T.pass, T.fail, T.failed = 0, 0, {}
T.current = "?"
local function check(cond, what)
	if cond then
		T.pass = T.pass + 1
		print("  ok   " .. what)
	else
		T.fail = T.fail + 1
		T.failed[T.current] = true
		print("  FAIL " .. what)
	end
end
local function eq(a, b, what) check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

-- World double ---------------------------------------------------------------------------------------------------

T.W = nil -- current world
T.shared = {} -- screenplay memory (readData/writeData): lost on restart
local now = 1800000000
local tmp = os.tmpname()
os.remove(tmp)
local STATE = tmp .. "-sc/"
assert(os.execute("mkdir -p '" .. STATE .. "'"))

local function newWorld()
	return { objects = {}, players = {}, nextOid = 1000, hooks = {}, moved = {} }
end

local Object = {}
Object.__index = Object
function Object:getObjectID() return self.id end
function Object:getParentID() return self.parent and self.parent.id or 0 end
function Object:getContainerObjectsSize() return #self.children end
function Object:getContainerObject(i) return self.children[i + 1] end
function Object:isPlayerCreature() return self.kind == "player" end
function Object:getTemplateObjectPath() return self.path end
function Object:getUseCount() return self.n end
function Object:getConditionDamage() return self.damage end

local function detach(item)
	local p = item.parent
	if p then
		for i, it in ipairs(p.children) do
			if it == item then table.remove(p.children, i) break end
		end
	end
	item.parent = nil
end
local function attach(item, container)
	detach(item)
	item.parent = container
	table.insert(container.children, item)
end

local function object(w, id, kind)
	local o = setmetatable({ id = id, kind = kind, children = {} }, Object)
	w.objects[id] = o
	return o
end

local function hook(w, name, ...)
	local fn = w.hooks[name]
	if fn then fn(...) end
end

-- Native call doubles. They mirror LuaCreatureObject.cpp: v1 (9ec243ac96) and v2 (§17 [A-10]).
local Player = setmetatable({}, { __index = Object })
Player.__index = Player
function Player:getFirstName() return self.name end
function Player:getPlayerObject() return self end
function Player:isOnline()
	if self.offlineAfter then
		self.offlineAfter = self.offlineAfter - 1
		if self.offlineAfter < 0 then self.online, self.offlineAfter = false, nil end
	end
	return self.online
end
function Player:getBankCredits() return self.bank end
function Player:getSlottedObject(slot) if slot == "inventory" then return self.inv end end
function Player:sendSystemMessage(msg) self.msg = msg end
function Player:getSupplyReceipt(key) return self.receipts[key] or "" end

local function inInventory(p, oid)
	local item = T.W.objects[oid]
	return item ~= nil and item.parent == p.inv and item or nil
end

-- v1: LuaCreatureObject::debitSupplyItem
function Player:debitSupplyItem(orderId, oid, template, damage, before, after, verifyOnly)
	local key, transition = "debit:" .. orderId .. ":" .. oid, before .. "/" .. after
	local object = T.W.objects[oid]
	if not self.online or not self:isOnline() then return nil end
	local proof = self.receipts[key]
	if proof then
		local returned = object ~= nil and (after == 0 and object.parent ~= nil or (object.n or 1) > after)
		return proof == transition and not returned
	end
	if verifyOnly or self.receipts[orderId] then return nil end
	hook(T.W, "lock", oid)
	local item = inInventory(self, oid)
	if not item or self.trading or item.path ~= template or item.damage ~= damage or math.max(1, item.n) ~= before then
		return nil
	end
	if after == 0 then
		detach(item)
		T.W.objects[oid] = nil
	else
		item.n = after
	end
	self.receipts[key] = transition
	hook(T.W, "changed", oid)
	return true
end

-- v1 IDL paySupplyContract(orderId, receiptId, amount); v2 passes a stamp as well ([A-10]).
function Player:paySupplyContract(key, value, amount, stampKey, stampValue)
	if self.receipts[key] then return self.receipts[key] == value end
	if amount <= 0 or self.bank + amount > 2000000000 then return false end
	if stampKey and not self.receipts[stampKey] then self.receipts[stampKey] = stampValue end
	self.receipts[key] = value
	self.bank = self.bank + amount
	return true
end

-- v2: LuaCreatureObject::debitSupplyPlan (§17 [A-10]).
function Player:debitSupplyPlan(stampKey, stampValue, template, plan, verifyOnly)
	if not self:isOnline() or self.trading then return "transient", {} end
	local steps = {}
	local function state(s)
		local proof = self.receipts[s.key]
		if proof then return proof == (s.before .. "/" .. s.after) and "proof" or "mismatch" end
		local item = inInventory(self, s.oid)
		if not item then return "absent" end
		if item.path ~= template or item.damage ~= s.damage or math.max(1, item.n) ~= s.before then return "changed" end
		return "before"
	end
	if verifyOnly then
		for i, s in ipairs(plan) do steps[i] = state(s) end
		return "ok", steps
	end
	local okAll = true
	for i, s in ipairs(plan) do
		local st = state(s)
		if st == "proof" then steps[i] = "proof"
		elseif st == "before" then steps[i] = "pending"
		else steps[i] = "refused"; okAll = false end
	end
	if not okAll then
		for i = 1, #plan do if steps[i] == "pending" then steps[i] = "notrun" end end
		return "refused", steps
	end
	local changed = false
	for i, s in ipairs(plan) do
		if steps[i] == "pending" then
			hook(T.W, "lock", s.oid) -- a cross-lock may let other tasks run here
			local item = inInventory(self, s.oid)
			if not self:isOnline() or self.trading or not item or state(s) ~= "before" then
				steps[i] = "refused"
				for j = i + 1, #plan do if steps[j] == "pending" then steps[j] = "notrun" end end
				return changed and "partial" or "refused", steps
			end
			if s.after == 0 then
				detach(item)
				T.W.objects[s.oid] = nil
			else
				item.n = s.after
			end
			if not self.receipts[stampKey] then self.receipts[stampKey] = stampValue end
			self.receipts[s.key] = s.before .. "/" .. s.after
			steps[i] = "done"
			changed = true
			hook(T.W, "changed", s.oid)
		end
	end
	return "done", steps
end

local function addPlayer(w, id, name)
	local p = setmetatable({ id = id, kind = "player", children = {}, name = name, online = true, bank = 0,
		receipts = {} }, Player)
	w.objects[id] = p
	p.inv = object(w, id + 100, "inventory")
	p.inv.parent = p
	w.players[id] = p
	return p
end

local function give(p, n, oid)
	T.W.nextOid = T.W.nextOid + 1
	oid = oid or T.W.nextOid
	local it = object(T.W, oid, "item")
	it.path, it.n, it.damage = MELON, n, 0
	attach(it, p.inv)
	return it
end

local function units(p)
	local n = 0
	for _, it in ipairs(p.inv.children) do
		if it.path == MELON then n = n + math.max(1, it.n) end
	end
	return n
end

-- The world as BerkeleyDB keeps it: copied only between ticks (§2).
local function snapshot(w)
	local s = { players = {}, items = {}, nextOid = w.nextOid }
	s.quest = {}
	for k,v in pairs(w.quest or {}) do s.quest[k] = v end
	for id, p in pairs(w.players) do
		local r = {}
		for k, v in pairs(p.receipts) do r[k] = v end
		s.players[id] = { name = p.name, bank = p.bank, receipts = r }
	end
	for id, o in pairs(w.objects) do
		if o.kind == "item" then
			s.items[id] = { n = o.n, damage = o.damage, path = o.path, parent = o.parent and o.parent.id }
		end
	end
	return s
end

local function restoreWorld(s)
	local w = newWorld()
	w.quest = {}
	for k,v in pairs(s.quest or {}) do w.quest[k] = v end
	w.nextOid = s.nextOid
	for id, p in pairs(s.players) do
		local q = addPlayer(w, id, p.name)
		q.bank = p.bank
		for k, v in pairs(p.receipts) do q.receipts[k] = v end
	end
	for id, it in pairs(s.items) do
		local o = object(w, id, "item")
		o.path, o.n, o.damage = it.path, it.n, it.damage
		if it.parent and w.objects[it.parent] then attach(o, w.objects[it.parent]) end
	end
	return w
end

-- Core3 globals ---------------------------------------------------------------------------------------------------

T.logs = {}
local function noop() end
ScreenPlay = { new = function(_, t) return t end }
registerScreenPlay = noop
createEvent = noop
LT_LOG, LT_WARNING = 1, 2
function logLua(_, text) table.insert(T.logs, text) end
function getQuestStatus(k) return (T.W.quest or {})[k] end
function setQuestStatus(k,v)
	T.W.quest = T.W.quest or {}
	T.W.quest[k] = v
end
function readData(k) return T.shared[k] or 0 end
function readStringData(k) return T.shared[k] or "" end
function writeData(k, v) T.shared[k] = v end
writeStringData = writeData
function readScreenPlayData(p, _, k) return (p.sp or {})[k] or "" end
function writeScreenPlayData(p, _, k, v) p.sp = p.sp or {}; p.sp[k] = v end
function getSceneObject(id) return T.W.objects[tonumber(id)] end
function SceneObject(o) return o end
CreatureObject, PlayerObject, TangibleObject = SceneObject, SceneObject, SceneObject
syncSupplyFile = function() return true end
supplyContractsVersion = function() return 2 end

local os_time = os.time
os.time = function(t) if t then return os_time(t) end return now end

local MODULES = { "config", "core", "ledger_file", "supply_contracts", "journal" }
local function loadModules()
	for _, m in ipairs(MODULES) do dofile(dir .. m .. ".lua") end
	SupplyContractsConfig.dir = STATE
	SupplyContractsConfig.seedAccounts = { ["city:mos_eisley"] = 20000 }
end

local function rmState()
	for _, f in ipairs({ "ledger.lua", "ledger.lua.tmp", "journal.lua", "journal.lua.tmp", "requests.txt",
		"status.json", "status.json.tmp", "terms.log" }) do
		os.remove(STATE .. f)
	end
end

-- What the kit's provisioning writes: an empty ledger and (v2) an empty terms log.
local function provision()
	rmState()
	loadModules()
	local L = SupplyContractsCore.emptyLedger(LEDGER_ID)
	assert(SupplyContractsFileStore.new(STATE .. "ledger.lua"):save(L))
	local f = assert(io.open(STATE .. "terms.log", "w"))
	f:close()
end

T.running = false
local function boot()
	T.shared = {}
	T.logs = {}
	loadModules()
	SupplyContracts:start()
	T.running = true
	for _, line in ipairs(T.logs) do
		if line:find("start failed") then T.running = false end
	end
end

local function tick()
	if not T.running then return false end
	T.logs = {}
	SupplyContracts:tick()
	for _, line in ipairs(T.logs) do
		if line:find("worker stopped") then T.running = false end
	end
	return T.running
end

T.lastSave = nil
local function worldSave() T.lastSave = snapshot(T.W) end
-- SIGKILL: the world returns to its last save, the ledger files stay, screenplay memory is gone.
local function crash()
	T.W = restoreWorld(T.lastSave)
	T.running = false
end
local function restart()
	worldSave()
	boot()
end

local function ledger() return SupplyContractsFileStore.new(STATE .. "ledger.lua"):load() end
local function editLedger(fn)
	local store = SupplyContractsFileStore.new(STATE .. "ledger.lua")
	local L = store:load()
	fn(L)
	assert(store:save(L))
end

local function view(id)
	local ok, v = pcall(function() return SupplyContracts:getOrder(id) end)
	return ok and v or nil
end

local function submit(p, id)
	SupplyContracts:requestSubmit(p, id)
	tick()
end

local function status(id)
	local L = ledger()
	local o = L.orders[id]
	if not o then return "none" end
	return o.status .. (o.review and ("/" .. o.review.reason) or "") .. (o.receipt and ("/" .. o.receipt.payoutState) or "")
end

local function counted(id)
	local L = ledger()
	local o = L.orders[id]
	return o and o.takenUnits or 0
end


T.check, T.eq = check, eq
T.newWorld, T.object, T.attach, T.detach, T.addPlayer, T.give, T.units = newWorld, object, attach, detach, addPlayer, give, units
T.snapshot, T.restoreWorld, T.loadModules, T.rmState, T.provision = snapshot, restoreWorld, loadModules, rmState, provision
T.boot, T.tick, T.worldSave, T.crash, T.restart = boot, tick, worldSave, crash, restart
T.ledger, T.editLedger, T.view, T.submit, T.status, T.counted = ledger, editLedger, view, submit, status, counted
T.MELON, T.LEDGER_ID, T.STATE = MELON, LEDGER_ID, STATE
T.setNow = function(t) now = t end
T.getNow = function() return now end
function T.fresh()
	T.W = newWorld()
	local ana = addPlayer(T.W, 11, "Ana")
	local ben = addPlayer(T.W, 12, "Ben")
	provision()
	worldSave()
	boot()
	tick() -- keepOpen creates sc-00001: 10 Maroj melons for 2,000
	worldSave()
	return ana, ben
end
function T.finish(label)
	rmState()
	os.execute("rmdir '" .. STATE .. "' 2>/dev/null")
	local names = {}
	for n in pairs(T.failed) do table.insert(names, n) end
	table.sort(names)
	print(string.format("\n%s TOTAL %d pass, %d fail%s", label, T.pass, T.fail,
		#names > 0 and (" (" .. table.concat(names, ", ") .. ")") or ""))
	if T.fail > 0 then os.exit(1) end
end
return T
end
