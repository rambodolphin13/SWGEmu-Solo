-- Solo: supply contracts v1, core3 binding (G6 First Shared Contract). Spec: docs/businesses/SUPPLY-CONTRACTS-V1.md.
--
-- NOT INCLUDED YET. To switch on (owner-approved deploy only), add to custom_scripts/screenplays/screenplays.lua:
--   includeFile("../custom_scripts/businesses/supply_contracts/config.lua")
--   includeFile("../custom_scripts/businesses/supply_contracts/core.lua")
--   includeFile("../custom_scripts/businesses/supply_contracts/ledger_file.lua")
--   includeFile("../custom_scripts/businesses/supply_contracts/supply_contracts.lua")
--
-- How it runs
--   * One worker: the tick chain below is the only code that changes the ledger. Core3 runs callbacks in several
--     Lua states and threads, so callers never change it themselves: they append a request line and the worker
--     handles requests one at a time. Two players submitting at once are simply handled in order.
--   * Files in bin/supply_contracts/:
--       ledger.lua     the ledger (replaced atomically; see ledger_file.lua)
--       requests.txt   one request per line, appended by any thread:  <requestId>|<action>|<orderId>|<playerOid>
--                      actions: submit, claim, release, collect (player); create <templateKey>, cancel (kit/GM,
--                      playerOid 0)
--       status.json    open orders, owed payouts and recent events, for the DevKit (rewritten after changes)
--   * Payment marker: readScreenPlayData(player, "SupplyContracts", "paid:<orderId>") = receiptId. Written in the
--     same callback that adds the credits. These are separate persistent objects (see spec section 10).
--
-- API for the board, bots and journal (safe from any thread; reads the ledger file, never writes it):
--   SupplyContracts:requestSubmit(pPlayer, orderId) / requestClaim / requestRelease / requestCollect  -> requestId
--   SupplyContracts:result(requestId)   -> code string once handled ("" before)
--   SupplyContracts:listOrders()        -> order views (core.lua SupplyContractsCore.view)
--   SupplyContracts:getOrder(orderId)   -> one view or nil
--   SupplyContracts:eventsSince(seq)    -> events after seq; act once per receiptId

SupplyContracts = ScreenPlay:new {
	numberOfActs = 1,
}

registerScreenPlay("SupplyContracts", true)

local SCREENPLAY = "SupplyContracts"

function SupplyContracts:log(msg)
	logLua(LT_LOG, "[SupplyContracts] " .. msg)
end

function SupplyContracts:warn(msg)
	logLua(LT_WARNING, "[SupplyContracts] " .. msg)
end

function SupplyContracts:path(name)
	return SupplyContractsConfig.dir .. name
end

-- Adapters -----------------------------------------------------------------------------------------------------

local function playerFor(cid)
	local p = getSceneObject(tonumber(cid))
	if p == nil or not SceneObject(p):isPlayerCreature() then
		return nil
	end
	return p
end

local function onlinePlayer(cid)
	local p = playerFor(cid)
	if p == nil then
		return nil
	end
	local pGhost = CreatureObject(p):getPlayerObject()
	if pGhost == nil or not PlayerObject(pGhost):isOnline() then
		return nil
	end
	return p
end

local function inventoryOf(pPlayer)
	return SceneObject(pPlayer):getSlottedObject("inventory")
end

-- An item counts only while it sits in the top level of the claimant's own inventory.
local function itemInInventory(oid, cid)
	local pItem = getSceneObject(tonumber(oid))
	if pItem == nil then
		return nil, nil
	end
	local p = playerFor(cid)
	local pInv = p and inventoryOf(p)
	if pInv == nil or SceneObject(pItem):getParentID() ~= SceneObject(pInv):getObjectID() then
		return pItem, false
	end
	return pItem, true
end

local function useCount(pItem)
	local n = TangibleObject(pItem):getUseCount()
	if n == nil or n < 1 then
		n = 1
	end
	return n
end

function SupplyContracts:adapters()
	local cfg = SupplyContractsConfig
	-- A destroyed object can still resolve by ID until Core3 releases its references.
	-- Remember only our own removals for this worker tick, never arbitrary moved goods.
	local removed = {}
	local goods = {
		online = function(cid)
			return onlinePlayer(cid) ~= nil
		end,
		items = function(cid)
			local out = {}
			local p = onlinePlayer(cid)
			local pInv = p and inventoryOf(p)
			if pInv == nil then
				return out
			end
			-- Core3 reuses the SceneObject wrapper when inspecting the previous item.
			for i = 0, SceneObject(pInv):getContainerObjectsSize() - 1 do
				local pItem = SceneObject(pInv):getContainerObject(i)
				local path = pItem and SceneObject(pItem):getTemplateObjectPath()
				if path ~= nil and path:find("^object/tangible/") then
					table.insert(out, {
						oid = SceneObject(pItem):getObjectID(),
						template = path,
						count = useCount(pItem),
						conditionDamage = TangibleObject(pItem):getConditionDamage(),
					})
				end
			end
			return out
		end,
		count = function(oid, cid)
			if removed[oid] then return nil end
			local pItem, inside = itemInInventory(oid, cid)
			if pItem == nil then
				return nil
			end
			if not inside then
				return -1
			end
			return useCount(pItem)
		end,
		setCount = function(oid, n)
			local pItem = getSceneObject(tonumber(oid))
			if pItem == nil or n < 1 then
				return false
			end
			TangibleObject(pItem):setUseCount(n)
			return true
		end,
		destroy = function(oid)
			local pItem = getSceneObject(tonumber(oid))
			if pItem == nil then
				return true
			end
			SceneObject(pItem):destroyObjectFromWorld()
			if SceneObject(pItem):getParentID() ~= 0 then return false end
			SceneObject(pItem):destroyObjectFromDatabase()
			removed[oid] = true
			return true
		end,
	}
	local wallet = {
		canReceive = function(cid, amount)
			local p = onlinePlayer(cid)
			return p ~= nil and CreatureObject(p):getBankCredits() + amount <= cfg.maxCredits
		end,
		marker = function(cid, orderId)
			local p = playerFor(cid)
			if p == nil then
				return nil
			end
			local v = readScreenPlayData(p, SCREENPLAY, "paid:" .. orderId)
			if v == nil or v == "" then
				return nil
			end
			return v
		end,
		pay = function(cid, amount, orderId, receiptId)
			local p = onlinePlayer(cid)
			if p == nil then
				return false
			end
			-- CreditObject first, then PlayerObject. This is not a database transaction.
			CreatureObject(p):addBankCredits(amount, true)
			writeScreenPlayData(p, SCREENPLAY, "paid:" .. orderId, receiptId)
			return true
		end,
	}
	return goods, wallet
end

function SupplyContracts:engine()
	local goods, wallet = self:adapters()
	local e = SupplyContractsCore.new({
		store = SupplyContractsFileStore.new(self:path("ledger.lua")):adapter(),
		goods = goods,
		wallet = wallet,
		clock = { now = os.time },
		config = SupplyContractsConfig,
		log = function(m) self:warn(m) end,
	})
	e.bootId = readData("sc:boot")
	return e
end

-- Start and tick -----------------------------------------------------------------------------------------------

function SupplyContracts:start()
	if not SupplyContractsConfig.enabled then
		return
	end
	-- bin/supply_contracts/ must exist (created by the deploy step); without it the first save fails and the
	-- worker stays off.
	local ok, err = pcall(function()
		local e = self:engine()
		local L = e:load()
		if L.boot == 0 then
			for account, amount in pairs(SupplyContractsConfig.seedAccounts or {}) do
				e:fund(account, amount, "seed")
			end
		end
		local r = e:startBoot()
		writeData("sc:boot", r.boot or 0)
	end)
	if not ok then
		self:warn("start failed, worker not running: " .. tostring(err))
		return
	end

	-- requests already in the file are from before this start: skip them (in-flight settlements recover anyway)
	writeStringData("sc:queueOffset", tostring(self:queueSize()))
	createEvent(SupplyContractsConfig.tickMs, "SupplyContracts", "tick", nil, "")
	self:log("worker started, boot " .. readData("sc:boot"))
end

function SupplyContracts:tick()
	local ok, err = pcall(function() self:tickBody() end)
	if not ok then
		self:warn("tick failed: " .. tostring(err))
	end
	createEvent(SupplyContractsConfig.tickMs, "SupplyContracts", "tick", nil, "")
end

function SupplyContracts:tickBody()
	local e = self:engine()
	local changed = self:handleRequests(e)
	if e:expireAll() then
		changed = true
	end
	if #e:reconcile() > 0 then
		changed = true
	end
	if self:keepOpen(e) then
		changed = true
	end
	if SupplyContractJournal then
		local ok, err = pcall(function() SupplyContractJournal:sync(e) end)
		if not ok then self:warn("journal update failed: " .. tostring(err)) end
	end
	if changed or readData("sc:statusAge") > 30 then
		self:writeStatus(e)
		writeData("sc:statusAge", 0)
	else
		writeData("sc:statusAge", readData("sc:statusAge") + 1)
	end
end

function SupplyContracts:keepOpen(e)
	local changed = false
	local live = { open = true, claimed = true, held = true, settling = true }
	local views = e:listOrders()
	for _, key in ipairs(SupplyContractsConfig.keepOpen or {}) do
		local found = false
		for _, v in ipairs(views) do
			if live[v.status] and v.templateKey == key then
				found = true
			end
		end
		local tpl = SupplyContractTemplates[key]
		if not found and tpl ~= nil then
			local r = e:createOrder(tpl, "keepOpen")
			if r.ok then
				changed = true
				self:log("opened " .. r.orderId .. " (" .. key .. ")")
			end
		end
	end
	return changed
end

-- Requests -----------------------------------------------------------------------------------------------------

function SupplyContracts:queueSize()
	local f = io.open(self:path("requests.txt"), "r")
	if f == nil then
		return 0
	end
	local size = f:seek("end")
	f:close()
	return size
end

function SupplyContracts:request(pPlayer, action, orderId)
	local oid = pPlayer and SceneObject(pPlayer):getObjectID() or 0
	local requestId = string.format("%s-%d-%d", tostring(oid), os.time(), math.random(100000, 999999))
	local f = io.open(self:path("requests.txt"), "a")
	if f == nil then
		self:warn("cannot append request " .. requestId)
		return nil
	end
	f:write(requestId .. "|" .. action .. "|" .. tostring(orderId or "") .. "|" .. tostring(oid) .. "\n")
	f:close()
	return requestId
end

function SupplyContracts:requestSubmit(pPlayer, orderId) return self:request(pPlayer, "submit", orderId) end
function SupplyContracts:requestClaim(pPlayer, orderId) return self:request(pPlayer, "claim", orderId) end
function SupplyContracts:requestRelease(pPlayer, orderId) return self:request(pPlayer, "release", orderId) end
function SupplyContracts:requestCollect(pPlayer) return self:request(pPlayer, "collect", "") end

function SupplyContracts:result(requestId)
	return readStringData("sc:result:" .. requestId)
end

function SupplyContracts:claimantFor(oid)
	local p = playerFor(oid)
	local name = p and CreatureObject(p):getFirstName() or tostring(oid)
	local kind = SupplyContractsConfig.botNames[string.lower(name)] and "bot" or "player"
	return { id = tostring(oid), name = name, kind = kind }
end

function SupplyContracts:handleRequests(e)
	local f = io.open(self:path("requests.txt"), "r")
	if f == nil then
		return false
	end
	local offset = tonumber(readStringData("sc:queueOffset")) or 0
	local size = f:seek("end")
	if size < offset then
		offset = 0 -- file was replaced
	end
	f:seek("set", offset)
	local text = f:read("*a") or ""
	f:close()
	-- only whole lines; a line still being appended waits for the next tick
	local lastNl = text:match(".*()\n")
	local lines = {}
	if lastNl ~= nil then
		for line in text:sub(1, lastNl):gmatch("([^\n]*)\n") do
			table.insert(lines, line)
		end
		offset = offset + lastNl
	end

	-- Preserve FIFO within each group, giving human claims and deliveries first chance this tick.
	local pending, bots = {}, {}
	for _, line in ipairs(lines) do
		line = line:gsub("\r", "")
		local requestId, action, orderId, oid = line:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
		if requestId ~= nil then
			local bot = SupplyContractBuyer and action == "submit" and tonumber(oid) and self:claimantFor(oid).kind == "bot"
			table.insert(bot and bots or pending, { requestId, action, orderId, oid })
		end
	end
	for _, request in ipairs(bots) do table.insert(pending, request) end
	for _, request in ipairs(pending) do
		local requestId, action, orderId, oid = table.unpack(request)
		local r = self:handle(e, requestId, action, orderId, oid)
		writeStringData("sc:result:" .. requestId, r.code or "")
		self:tell(oid, r)
		self:log(requestId .. " " .. action .. " " .. orderId .. " -> " .. tostring(r.code))
	end
	writeStringData("sc:queueOffset", tostring(offset))
	return #pending > 0
end

function SupplyContracts:handle(e, requestId, action, orderId, oid)
	local ok, r = pcall(function()
		if action == "submit" or action == "claim" then
			local who = self:claimantFor(oid)
			if SupplyContractBuyer and who.kind == "bot" then
				if action == "claim" or not SupplyContractBuyer:eligible(e, who, orderId) then
					return { ok = false, code = "player_priority", message = "order reserved for players" }
				end
			end
			if action == "claim" then return e:claim(orderId, who) end
			return e:submit(orderId, who, requestId)
		elseif action == "release" then
			return e:release(orderId, tostring(oid))
		elseif action == "collect" then
			return e:collectOwed(tostring(oid))
		elseif action == "cancel" then
			return e:cancel(orderId, "kit")
		elseif action == "create" then
			local tpl = SupplyContractTemplates[orderId]
			if tpl == nil then
				return { ok = false, code = "unknown_template", message = "no template " .. orderId }
			end
			return e:createOrder(tpl, "kit")
		end
		return { ok = false, code = "unknown_action", message = "unknown action " .. tostring(action) }
	end)
	if not ok then
		self:warn("request " .. requestId .. " failed: " .. tostring(r))
		return { ok = false, code = "error", message = "the request failed; nothing was lost, try again later" }
	end
	return r
end

function SupplyContracts:tell(oid, r)
	local p = onlinePlayer(oid)
	if p ~= nil and r.message ~= nil then
		CreatureObject(p):sendSystemMessage("Supply contract: " .. r.message)
	end
end

-- Read side ----------------------------------------------------------------------------------------------------

function SupplyContracts:getOwedBalance(playerId)
	local amount = 0
	for _, entry in ipairs(self:engine():load().owed[tostring(playerId)] or {}) do
		amount = amount + entry.amount
	end
	return amount
end

function SupplyContracts:listOrders()
	return self:engine():listOrders()
end

function SupplyContracts:getOrder(orderId)
	return self:engine():getOrder(orderId)
end

function SupplyContracts:eventsSince(seq)
	return self:engine():eventsSince(seq)
end

-- status.json for the DevKit ---------------------------------------------------------------------------------

local function json(v)
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "boolean" then
		return tostring(v)
	elseif t == "number" then
		if v == math.floor(v) then
			return string.format("%d", v)
		end
		return string.format("%.6g", v)
	elseif t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c)
			local map = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
			return map[c] or string.format("\\u%04x", c:byte())
		end) .. '"'
	elseif t == "table" then
		local n = #v
		local isArray = n > 0 or next(v) == nil
		if isArray then
			for k in pairs(v) do
				if type(k) ~= "number" or k < 1 or k > n then
					isArray = false
					break
				end
			end
		end
		local parts = {}
		if isArray then
			for i = 1, n do
				table.insert(parts, json(v[i]))
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local keys = {}
		for k in pairs(v) do
			table.insert(keys, tostring(k))
		end
		table.sort(keys)
		for _, k in ipairs(keys) do
			local val = v[k]
			if val == nil then
				val = v[tonumber(k)]
			end
			table.insert(parts, json(k) .. ":" .. json(val))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end
SupplyContracts.json = json

function SupplyContracts:writeStatus(e)
	local L = e:load()
	local recent = {}
	for i = math.max(1, #L.events - 49), #L.events do
		table.insert(recent, L.events[i])
	end
	local okAudit, problems = SupplyContractsCore.audit(L)
	local doc = {
		at = os.time(),
		boot = L.boot,
		seq = L.seq,
		accounts = L.accounts,
		orders = e:listOrders(),
		owed = L.owed,
		events = recent,
		audit = { ok = okAudit, problems = problems },
	}
	local tmp = self:path("status.json.tmp")
	local f = io.open(tmp, "w")
	if f == nil then
		return
	end
	f:write(json(doc))
	f:close()
	os.rename(tmp, self:path("status.json"))
end
