-- From Solo root: lua5.3 docs/businesses/tests/supply_contract_board_test.lua
-- Real worker, file store, SUI templates and callbacks. Only engine objects and time are doubles.
local scripts = "MMOCoreORB/bin/scripts/"
local dir = scripts .. "custom_scripts/businesses/supply_contracts/"
local passed = 0
local function eq(actual, expected, name)
	assert(actual == expected, name .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	passed = passed + 1
end
local function noop() end
local shared, objects, now = {}, {}, 1800000000
local quest = {}
function getQuestStatus(k) return quest[k] end
function setQuestStatus(k,v) quest[k] = v end
os.time = function() return now end
ScreenPlay = { new = function(_, t) return t end }
registerScreenPlay, createEvent = noop, noop
function logLua(_, text) assert(not text:find("failed"), text) end
function readData(k) return shared[k] or 0 end
function readStringData(k) return shared[k] or "" end
function writeData(k, v) shared[k] = v end
writeStringData = writeData
function readScreenPlayData(p, _, k) return p[k] end
function writeScreenPlayData(p, _, k, v) p[k] = v end
function getSceneObject(id) return objects[id] end
function SceneObject(obj) return obj end
PlayerObject, CreatureObject, TangibleObject = SceneObject, SceneObject, SceneObject
local function object(id, parent)
	local o = { id = id, parent = parent, children = {} }
	objects[id] = o
	function o:getObjectID() return self.id end
	function o:getParentID() return self.parent and self.parent.id or 0 end
	function o:getContainerObjectsSize() return #self.children end
	function o:getContainerObject(i) return self.children[i+1] end
	return o
end
local room = object(1082877)
local function player(id, name)
	local p = object(id, room)
	p.inv, p.bank = object(id+100, p), 0
	function p:isPlayerCreature() return true end
	function p:getFirstName() return name end
	function p:getPlayerObject() return self end
	function p:isOnline() return true end
	function p:getBankCredits() return self.bank end
	p.receipts = {}
	-- Mirrors LuaCreatureObject::debitSupplyPlan (v2, design §17 [A-10]): proofs and the store stamp share the
	-- wallet's receipt map with the payment marker.
	function p:debitSupplyPlan(stampKey, stampValue, template, plan, verify)
		local function state(s)
			local proof = self.receipts[s.key]
			if proof then return proof == s.before .. "/" .. s.after and "proof" or "mismatch" end
			local item = objects[s.oid]
			if not item or item.parent ~= self.inv then return "absent" end
			if item.path ~= template or item.damage ~= s.damage or math.max(1, item.n) ~= s.before then return "changed" end
			return "before"
		end
		local steps, changed = {}, false
		for i, s in ipairs(plan) do steps[i] = state(s) end
		if verify then return "ok", steps end
		for i, st in ipairs(steps) do
			if st ~= "proof" and st ~= "before" then
				for j = 1, #plan do steps[j] = steps[j] == "proof" and "proof" or (j == i and "refused" or "notrun") end
				return "refused", steps
			end
		end
		for i, s in ipairs(plan) do
			if steps[i] == "before" then
				if state(s) ~= "before" then
					steps[i] = "refused"
					for j = i + 1, #plan do if steps[j] == "before" then steps[j] = "notrun" end end
					return changed and "partial" or "refused", steps
				end
				local item = objects[s.oid]
				if s.after == 0 then
					item:destroyObjectFromWorld()
					item:destroyObjectFromDatabase()
				else item.n = s.after end
				if not self.receipts[stampKey] then self.receipts[stampKey] = stampValue end
				self.receipts[s.key], steps[i], changed = s.before .. "/" .. s.after, "done", true
				if self.onDebit then self.onDebit(s.oid) end
			end
		end
		return "done", steps
	end
	function p:getSupplyReceipt(key) return self.receipts[key] or "" end
	function p:paySupplyContract(key, marker, amount, stampKey, stampValue)
		if self.receipts[key] then return self.receipts[key] == marker end
		if stampKey and not self.receipts[stampKey] then self.receipts[stampKey] = stampValue end
		self.receipts[key], self.bank = marker, self.bank + amount
		return true
	end
	function p:getSlottedObject(slot) if slot == "inventory" then return self.inv end end
	function p:sendSystemMessage(msg) self.msg = msg end
	return p
end
local ana, bot = player(11, "Ana"), player(12, "LiRaVa")
local function stack(inv, id, n)
	local item = object(id, inv)
	item.n, item.damage = n, 0
	item.path = SupplyContractTemplates.mos_eisley_cantina_maroj.goods.template
	function item:getTemplateObjectPath() return self.path end
	function item:getUseCount() return self.n end
	function item:setUseCount(v) self.n = v end
	function item:getConditionDamage() return self.damage end
	function item:destroyObjectFromWorld()
		self.parent = nil
		for i, it in ipairs(inv.children) do
			if it == self then table.remove(inv.children, i) break end
		end
	end
	function item:destroyObjectFromDatabase() objects[id] = nil end
	table.insert(inv.children, item)
	return item
end

dofile(scripts .. "screenplays/sui/SuiTemplate.lua")
dofile(scripts .. "screenplays/sui/SuiListBox.lua")
LuaSuiBoxPage = SceneObject
function LuaSuiPageData(template)
	if type(template) == "table" then return template end
	local page = { setDefaultCallback = noop, subscribeToPropertyForEvent = noop, addDataItem = noop, values = {} }
	function page:_getObject() return self end
	function page:getSuiPageData() return self end
	function page:setProperty(widget, _, value) self[widget] = value end
	function page:setStoredData(k, v) self.values[k] = v end
	function page:getStoredData(k) return self.values[k] end
	return page
end
function LuaSuiManager()
	return { sendSuiPage = function(_, p, page, play, fn)
		p.page = page
		page.callback = function(event, index) _G[play][fn](_G[play], p, page, event, index) end
	end }
end
local function index(page, choice)
	for k, v in pairs(page.values) do if v == choice then return k end end
end
local function click(page, choice)
	page.callback(0, assert(index(page, choice), "missing choice " .. choice))
end
local function contains(page, fragment)
	for _, v in pairs(page) do if type(v) == "string" and v:find(fragment, 1, true) then return true end end
	return false
end

supplyContractsVersion = function() return 2 end
for _, file in ipairs({"config","core","ledger_file","supply_contracts","journal","buyer","board"}) do
	dofile(dir .. file .. ".lua")
end
local sc, journal, buyer, cfg = SupplyContracts, SupplyContractJournal, SupplyContractBuyer, SupplyContractsConfig
local prefix = os.tmpname()
cfg.dir = prefix .. "-"
local ledger = SupplyContractsFileStore.new(sc:path("ledger.lua"))
local journalFile = SupplyContractsFileStore.new(sc:path("journal.lua"))
local function edit(fn)
	local l = ledger:load()
	fn(l)
	assert(ledger:save(l))
end
-- A real partial delivery: the second stack leaves the inventory after the first is taken, so the order is held
-- with `units` counted (v2 [A-4]).
local heldN = 0
local function held(id, units)
	heldN = heldN + 1
	for _, it in ipairs(ana.inv.children) do it.parent = room end -- leftovers go to the bank vault
	ana.inv.children = {}
	local first = stack(ana.inv, 9000 + heldN * 10, units)
	local second = stack(ana.inv, 9000 + heldN * 10 + 1, 10)
	ana.onDebit = function()
		second:destroyObjectFromWorld()
		second:destroyObjectFromDatabase()
		ana.onDebit = nil
	end
	sc:requestSubmit(ana, id)
	sc:tickBody()
	assert(first.parent == nil and sc:getOrder(id).status == "held", "held setup")
end
local LEDGER_ID = "00112233aabbccdd"
local function provision()
	assert(ledger:save(SupplyContractsCore.emptyLedger(LEDGER_ID)))
	local f = assert(io.open(sc:path("terms.log"), "w"))
	f:close()
	os.remove(sc:path("requests.txt"))
	os.remove(sc:path("journal.lua"))
end
local function open()
	for _, o in ipairs(sc:listOrders()) do if o.status == "open" then return o.orderId end end
end
local function run()
	syncSupplyFile = function() return true end
	provision()
	sc:start()
	sc:tickBody()
	local id = open()
	sc:openBoard(ana)
	eq(contains(ana.page, "[open]"), true, "open listing")
	ana.page.callback(1, "0")
	eq(sc:queueSize(), 0, "cancel ignored")
	click(ana.page, "view:" .. id)
	for _, fragment in ipairs({"Mos Eisley Cantina", "kitchen steward", "Maroj melons x10", "10 missing", "2000 credits", "Due ", "UTC"}) do
		eq(contains(ana.page, fragment), true, fragment)
	end
	local stale = ana.page
	click(stale, "claim:" .. id)
	eq(sc:getOrder(id).status, "open", "asynchronous claim")
	eq(ana.msg:find("Queued") ~= nil, true, "queued message")
	sc:tickBody()
	eq(sc:getOrder(id).status, "claimed", "worker claim")
	sc:openBoard(bot)
	eq(contains(bot.page, "claimed - Ana"), true, "holder shown")
	click(bot.page, "view:" .. id)
	eq(index(bot.page, "submit:" .. id), nil, "other cannot deliver")
	sc:openBoard(ana)
	click(ana.page, "view:" .. id)
	click(ana.page, "release:" .. id)
	sc:tickBody()
	eq(open(), id, "release")
	held(id, 4)
	sc:openBoard(bot)
	click(bot.page, "view:" .. id)
	eq(index(bot.page, "submit:" .. id), nil, "held private action")
	sc:openBoard(ana)
	eq(contains(ana.page, "held - Ana"), true, "held listing")
	click(ana.page, "view:" .. id)
	eq(contains(ana.page, "Deliver remaining (6)"), true, "remaining")
	stack(ana.inv, 501, 8)
	click(ana.page, "submit:" .. id)
	eq(ana.bank, 0, "queued only")
	sc:tickBody()
	eq(ana.bank, 2000, "worker pays once")
	eq(objects[501].n, 2, "only missing consumed")
	local size = sc:queueSize()
	click(stale, "submit:" .. id)
	eq(sc:queueSize(), size, "stale row cannot target next order")
	local rows, counts = journal:read(ana.id)
	local issuer = "mos_eisley_cantina_kitchen"
	eq(#rows, 1, "one receipt")
	eq(counts[issuer], 1, "one job")
	eq(#journal:read(bot.id), 0, "private journal")
	click(ana.page, "journal")
	click(ana.page, "receipt:" .. id .. "-r1")
	eq(contains(ana.page, "next week"), true, "follow-up")
	local second = open()
	held(second, 3)
	ana.bank = cfg.maxCredits
	assert(sc:engine():cancel(second, "test").ok)
	sc:tickBody()
	eq(sc:getOwedBalance(ana.id), 600, "partial owed")
	eq(sc:getOwedBalance(bot.id), 0, "separate balance")
	sc:openBoard(ana)
	eq(contains(ana.page, "Collect owed payouts (600 credits)"), true, "collection action")
	local collect = ana.page
	click(collect, "collect")
	sc:tickBody()
	eq(sc:getOwedBalance(ana.id), 600, "full bank")
	ana.bank = 2000
	click(collect, "collect")
	click(collect, "collect")
	eq(ana.bank, 2000, "collection queued")
	sc:tickBody()
	eq(ana.bank, 2600, "collected once")
	eq(sc:getOwedBalance(ana.id), 0, "cleared")
	sc:openBoard(ana)
	eq(index(ana.page, "collect"), nil, "hide when clear")
	click(ana.page, "journal")
	click(ana.page, "receipt:" .. second .. "-p1")
	eq(contains(ana.page, "(paid)"), true, "current payment status")
	local third = open()
	held(third, 2)
	now = sc:getOrder(third).deadline + 1
	sc:tickBody()
	eq(sc:getOwedBalance(ana.id), 400, "expiry issues the pro-rata receipt as owed first (v2 [A-5])")
	sc:tickBody()
	eq(ana.bank, 3000, "expired pro rata")
	local cursor = journalFile:load().lastSeq
	edit(function(l)
		local e = sc:engine()
		e:event(l, "replay", l.orders[id], {receiptId = id .. "-r1"})
		local r = l.orders[id].receipt -- a duplicate of the real event: load() checks events against receipts
		e:event(l, "settled", l.orders[id], {receiptId = r.receiptId, claimantId = r.claimantId,
			claimantKind = r.claimantKind, net = r.net, fee = r.fee, units = r.units, payoutState = r.payoutState})
		e:event(l, "cancelled", l.orders[second])
		e:event(l, "expired", l.orders[third])
	end)
	local save = SupplyContractsFileStore.save
	SupplyContractsFileStore.save = function() return false, "simulated journal write failure" end
	local synced = pcall(function() journal:sync(sc:engine()) end)
	SupplyContractsFileStore.save = save
	eq(synced, false, "failed checkpoint reported")
	eq(journalFile:load().lastSeq, cursor, "failed checkpoint keeps cursor")
	dofile(dir .. "journal.lua")
	journal = SupplyContractJournal
	journal:sync(sc:engine())
	rows, counts = journal:read(ana.id)
	eq(#rows, 3, "replays and duplicate closes after reload")
	eq(counts[issuer], 1, "no extra standing")
	eq(journalFile:load().entries[third .. "-p1"].closedBy, "expired", "expiry receipt")
	eq(journalFile:load().entries[second .. "-p1"].partial, true, "cancel receipt")
	eq(journalFile:load().lastSeq, ledger:load().seq, "persisted checkpoint")
	assert(journalFile:save({ lastSeq = ledger:load().seq, entries = {}, standing = {} }))
	edit(function(l)
		sc:engine():event(l, "replay", l.orders[id], {receiptId = id .. "-r1"})
	end)
	journal:sync(sc:engine())
	eq(#journal:read(ana.id), 3, "a cleared journal is rebuilt from the receipts, not from events (v2)")
	assert(journalFile:save({ lastSeq = 0, entries = {}, standing = {} }))
	journal:sync(sc:engine())
	eq(#journal:read(ana.id), 3, "rebuild from events")
	local fourth = open()
	local bag = stack(bot.inv, 502, 1)
	bag.path = "object/tangible/bag.iff"
	stack(bag, 503, 99)
	local supply = stack(bot.inv, 504, 10)
	local early = sc:requestSubmit(bot, fourth)
	local claim = sc:requestClaim(bot, fourth)
	sc:tickBody()
	eq(sc:result(early), "player_priority", "raw submission respects grace")
	eq(sc:result(claim), "player_priority", "bot cannot reserve")
	eq(buyer:trySubmit(ana), nil, "human excluded")
	now = now + cfg.botGraceSeconds - 1
	eq(buyer:trySubmit(bot), nil, "player grace")
	now = now + 1
	supply.damage = 1
	eq(buyer:trySubmit(bot), nil, "damaged and nested excluded")
	supply.damage, supply.n = 0, 9
	eq(buyer:trySubmit(bot), nil, "short stock")
	supply.n = 10
	bot.parent = nil
	eq(buyer:trySubmit(bot), nil, "wrong venue")
	bot.parent = room
	local moved = assert(buyer:trySubmit(bot))
	bot.parent = nil
	sc:tickBody()
	eq(sc:result(moved), "player_priority", "worker checks venue")
	bot.parent = room
	local req = assert(buyer:trySubmit(bot))
	sc:requestClaim(ana, fourth)
	sc:tickBody()
	eq(sc:result(req), "player_priority", "later human wins same tick")
	eq(buyer:trySubmit(bot), nil, "skip player claim")
	eq(bot.bank, 0, "no bot payout")
	now = now + cfg.claimMinutes * 60
	sc:tickBody()
	eq(sc:getOrder(fourth).status, "open", "worker persists lapsed claim")
	eq(sc:getOrder(fourth).claimant, nil, "lapsed claimant cleared")
	req = assert(buyer:trySubmit(bot))
	local reserve = cfg.botReserve
	cfg.botReserve = 20000
	sc:tickBody()
	eq(sc:result(req), "player_priority", "reserve rechecked")
	eq(buyer:trySubmit(bot), nil, "reserve enforced")
	cfg.botReserve = reserve
	cfg.maxEvents = 2
	req = assert(buyer:trySubmit(bot))
	sc:tickBody()
	eq(sc:result(req), "settled", "real worker delivery")
	eq(bot.bank, 2000, "bot paid")
	eq(#bot.inv.children, 1, "bag untouched")
	eq(sc:getOrder(fourth).receipt.claimantKind, "bot", "case insensitive")
	rows, counts = journal:read(bot.id)
	eq(#rows, 1, "recover rotated event gap")
	eq(counts[issuer], nil, "no bot standing")
	eq(#journal:read(ana.id), 3, "backfill idempotent")
	stack(bot.inv, 505, 10)
	eq(buyer:trySubmit(bot), nil, "new order protected")
	eq(SupplyContractsCore.audit(ledger:load()), true, "escrow audit")
end
-- SWG-024: restart with the same ledger and the previous world save (receipt map rolled back with it).
local function firstTick()
	syncSupplyFile = function() return true end
	provision()
	sc:start()
	sc:tickBody()
	for id = 201, 210 do stack(ana.inv, id, 1) end
	sc:requestSubmit(ana, "sc-00001")
	sc:tickBody()
	eq(ana.bank, 2000, "first delivery")
	eq(#ana.inv.children, 0, "first debit")
	eq(open(), "sc-00002", "replacement order")
	shared, ana.bank, ana.receipts, ana["paid:sc-00001"] = {}, 0, {}, nil
	for id = 201, 210 do stack(ana.inv, id, 1) end
	sc:start()
	local second = sc:requestSubmit(ana, "sc-00002")
	sc:tickBody()
	eq(ana.bank, 2000, "one debit on restart, even with a queued second delivery")
	eq(#ana.inv.children, 0, "restored stock debited once")
	eq(sc:result(second), "insufficient_stock", "recovery precedes queue")
	eq(open(), "sc-00002", "no second settlement")
	eq(SupplyContractsCore.audit(ledger:load()), true, "consistent escrow")
end
-- Offline time (goal 11 decision 2, owner 2026-12-18): the bots' grace day pauses while the server is stopped, so a
-- bot waits for 24 h of running time after an order is posted. getServerDowntime is the core3 binding.
local function graceThroughStop()
	syncSupplyFile = function() return true end
	local DT = { total = 7000 }
	getServerDowntime = function() return DT.total, true end
	provision()
	sc:start()
	sc:tickBody()
	local id = open()
	bot.parent = room
	stack(bot.inv, 701, 10)
	now = now + 20 * 3600
	sc:tickBody()
	shared = {}
	now, DT.total = now + 10 * 3600, DT.total + 10 * 3600
	sc:start()
	sc:tickBody()
	eq(sc:getOrder(id).pausedSeconds, 10 * 3600, "the 10 h stop is paused")
	eq(buyer:trySubmit(bot), nil, "30 h after posting, 20 h of it running: still the players' day")
	now = now + 4 * 3600 - 1
	eq(buyer:trySubmit(bot), nil, "one second short of 24 h running")
	now = now + 1
	local req = buyer:trySubmit(bot)
	eq(req ~= nil, true, "after 24 h of running time the bot may deliver")
	sc:tickBody()
	eq(sc:result(req), "settled", "bot delivery settles")
	getServerDowntime = nil
end
local ok, err = pcall(run)
for _, file in ipairs({"ledger.lua","journal.lua","requests.txt","status.json","terms.log"}) do os.remove(sc:path(file)) end
os.remove(prefix)
if not ok then error(err) end
shared, ana.bank, ana.receipts, ana.inv.children = {}, 0, {}, {}
cfg.maxEvents = 500
ok, err = pcall(firstTick)
for _, file in ipairs({"ledger.lua","journal.lua","requests.txt","status.json","terms.log"}) do os.remove(sc:path(file)) end
if not ok then error(err) end
shared, bot.bank, bot.receipts, bot.inv.children = {}, 0, {}, {}
ana.bank, ana.receipts, ana.inv.children = 0, {}, {}
for k in pairs(quest) do quest[k] = nil end -- payee records of the earlier ledger (same ledger ID)
ok, err = pcall(graceThroughStop)
getServerDowntime = nil
for _, file in ipairs({"ledger.lua","journal.lua","requests.txt","status.json","terms.log"}) do os.remove(sc:path(file)) end
if not ok then error(err) end
print("BOARD TOTAL " .. passed .. " pass, 0 fail")
