-- Solo: supply contracts v2 (option A), core3 binding (G6 First Shared Contract).
-- Spec: docs/businesses/SUPPLY-CONTRACTS-V1.md (order, board, journal) and SUPPLY-CONTRACTS-V2-DESIGN.md §17.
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
--   * Files in bin/supply_contracts/ (created by `swg supply provision`, never by the server):
--       ledger.lua     the ledger (replaced atomically; see ledger_file.lua)
--       terms.log      append-only order terms; every order must match its line (design §5, [A-8])
--       requests.txt   one request per line, appended by any thread:  <requestId>|<action>|<orderId>|<playerOid>
--                      actions: submit, claim, release, collect (player); create <templateKey>, cancel,
--                      amend (|k=v,...), resolve (|decision|note|flags) (kit, playerOid 0). The ledger keeps the
--                      read position and the IDs it handled, so a restart neither skips nor repeats a request.
--       status.json    orders, reviews and recent events, for the DevKit (rewritten after changes)
--   * Only the CreditObject receipt map proves debits and payment ([A-1]). Nothing else is a payment record.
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

local function nonEmpty(v)
	if v == nil or v == "" then
		return nil
	end
	return v
end

local function inventoryOf(pPlayer)
	return SceneObject(pPlayer):getSlottedObject("inventory")
end

local function useCount(pItem)
	local n = TangibleObject(pItem):getUseCount()
	if n == nil or n < 1 then
		n = 1
	end
	return assert(math.tointeger(n))
end

function SupplyContracts:adapters()
	local cfg = SupplyContractsConfig
	local goods = {
		online = function(cid)
			return onlinePlayer(cid) ~= nil
		end,
		exists = function(cid)
			return playerFor(cid) ~= nil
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
						conditionDamage = assert(math.tointeger(TangibleObject(pItem):getConditionDamage())),
					})
				end
			end
			return out
		end,
		-- LuaCreatureObject::debitSupplyPlan ([A-10]): one locked check of every step, then the changes, each with
		-- its proof in the receipt map. "transient" when the claimant is offline or trading.
		plan = function(cid, stampKey, stampValue, template, steps, verifyOnly)
			local p = onlinePlayer(cid)
			if p == nil then
				return "transient", {}
			end
			local code, states = CreatureObject(p):debitSupplyPlan(stampKey, stampValue, template, steps,
				verifyOnly == true)
			-- nil: the native refused its arguments (a bug, nothing changed); stop the worker rather than wait
			assert(code ~= nil, "debitSupplyPlan refused its arguments")
			return code, states or {}
		end,
	}
	local wallet = {
		proof = function(cid, key)
			local p = playerFor(cid)
			if p == nil then
				return nil
			end
			return nonEmpty(CreatureObject(p):getSupplyReceipt(key))
		end,
		canReceive = function(cid, amount)
			local p = onlinePlayer(cid)
			return p ~= nil and CreatureObject(p):getBankCredits() + amount <= cfg.maxCredits
		end,
		-- World-side lookup for a different supplier after a ledger rollback.
		-- Only the wallet marker can confirm a payment.
		payee = function(key)
			return getQuestStatus("supply/payee/" .. key)
		end,
		pay = function(cid, key, marker, amount, stampKey, stampValue)
			local p = onlinePlayer(cid)
			if p == nil then
				return false
			end
			local index = "supply/payee/" .. key
			local prior = getQuestStatus(index)
			if prior and prior ~= cid then return false end
			-- Reserve before paying. An interrupted reservation can be retried
			-- by this supplier, but must never authorize a second supplier.
			setQuestStatus(index, cid)
			assert(getQuestStatus(index) == cid, "payment index unavailable")
			return CreatureObject(p):paySupplyContract(key, marker, amount, stampKey, stampValue)
		end,
	}
	return goods, wallet
end

-- terms.log: read whole; append one line and fsync it (and the directory when the file is new).
function SupplyContracts:termsAdapter()
	local path = self:path("terms.log")
	return {
		read = function()
			local f, err, errno = io.open(path, "r")
			if f == nil then
				if errno == 2 then return nil end
				error("cannot open " .. path .. ": " .. tostring(err), 0)
			end
			local text = f:read("*a")
			f:close()
			return text
		end,
		append = function(line)
			local f, err = io.open(path, "r")
			if f == nil then
				return false, "terms.log missing: " .. tostring(err)
			end
			local size = f:seek("end")
			local last = ""
			if size > 0 then
				f:seek("set", size - 1)
				last = f:read(1)
			end
			f:close()
			local out = assert(io.open(path, "a"))
			-- an interrupted earlier append left half a line: close it so the new line stands alone
			local ok, werr = out:write((size > 0 and last ~= "\n") and ("\n" .. line) or line)
			local flushed = ok and out:flush()
			local closed = out:close()
			if not ok or not flushed or not closed then
				return false, werr or "terms.log write failed"
			end
			if not syncSupplyFile(path) then
				return false, "terms.log sync failed"
			end
			return true
		end,
	}
end

function SupplyContracts:engine()
	local goods, wallet = self:adapters()
	local e = SupplyContractsCore.new({
		store = SupplyContractsFileStore.new(self:path("ledger.lua")):adapter(),
		terms = self:termsAdapter(),
		goods = goods,
		wallet = wallet,
		clock = { now = os.time },
		config = SupplyContractsConfig,
		log = function(m) self:warn(m) end,
	})
	local boot = readData("sc:boot")
	if boot ~= nil and boot ~= 0 then
		e.bootId = boot
	end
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
		assert(syncSupplyFile and supplyContractsVersion and supplyContractsVersion() >= 2,
			"requires the supply contracts v2 Core3 build")
		local e = self:engine()
		local r = e:startBoot(SupplyContractsConfig.seedAccounts)
		assert(r.ok, r.message)
		writeData("sc:boot", r.boot)
	end)
	if not ok then
		self:warn("start failed, worker not running: " .. tostring(err))
		return
	end

	-- the ledger keeps the request position ([A-12]): requests written while the worker was down run now
	createEvent(SupplyContractsConfig.tickMs, "SupplyContracts", "tick", nil, "")
	self:log("worker started, boot " .. readData("sc:boot"))
end

function SupplyContracts:tick()
	local ok, err = pcall(function() self:tickBody() end)
	if not ok then
		self:warn("tick failed, worker stopped: " .. tostring(err))
		return
	end
	createEvent(SupplyContractsConfig.tickMs, "SupplyContracts", "tick", nil, "")
end

-- Offline time (goal 11 decision 2): pause deadlines, claims and the bots' grace day by the time the server was
-- stopped (or a forward clock jump the downtime clock counts as a stop). Runs first in every tick; the clock is read
-- each time, the ledger only when its total changed.
function SupplyContracts:absorbDowntime(e)
	if not getServerDowntime then
		return false
	end
	local total, tracking = getServerDowntime()
	if not tracking or math.type(total) ~= "integer" or readData("sc:downtime") == total + 1 then
		return false
	end
	local r = e:absorbDowntime(total)
	assert(r.ok, r.message)
	writeData("sc:downtime", total + 1)
	if r.paused > 0 then
		self:log("server was stopped " .. r.paused .. " s: " .. r.message)
	end
	return r.orders > 0
end

function SupplyContracts:tickBody()
	local e = self:engine()
	local changed = self:absorbDowntime(e)
	changed = #e:reconcile() > 0 or changed
	assert(not e.storageError, e.storageError)
	changed = self:handleRequests(e) or changed
	assert(not e.storageError, e.storageError)
	if e:expireAll() then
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
	local live = { open = true, claimed = true, held = true, settling = true, review = true }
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
	local wrote = f:write(requestId .. "|" .. action .. "|" .. tostring(orderId or "") .. "|" .. tostring(oid) .. "\n")
	local closed = f:close()
	if not wrote or not closed then
		self:warn("cannot persist request " .. requestId)
		return nil
	end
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
	local L = e:load()
	local offset = L.queue.offset
	local size = f:seek("end")
	if size < offset then
		self:warn("requests.txt is shorter than the saved position: reading it from the start")
		offset = 0
	end
	f:seek("set", offset)
	local text = f:read("*a") or ""
	f:close()
	-- only whole lines; a line still being appended waits for the next tick
	local lines = {}
	local pos = offset
	for line in text:gmatch("([^\n]*)\n") do
		pos = pos + #line + 1
		table.insert(lines, { line = line:gsub("\r", ""), after = pos })
	end
	if #lines == 0 then
		return false
	end

	-- Preserve FIFO within each group, giving human claims and deliveries first chance this tick.
	local pending, bots = {}, {}
	local done = {}
	-- the saved position only ever covers a prefix of lines that are all handled (bots run after humans)
	local function prefix()
		local i = 0
		while done[i + 1] do i = i + 1 end
		return i == 0 and offset or lines[i].after
	end
	for index, entry in ipairs(lines) do
		local fields = {}
		for field in (entry.line .. "|"):gmatch("([^|]*)|") do table.insert(fields, field) end
		local requestId, action, orderId, oid = fields[1], fields[2], fields[3], fields[4]
		local req = { requestId, action, orderId, oid, { table.unpack(fields, 5) }, index }
		if requestId == nil or requestId == "" or oid == nil then
			req = { nil, nil, nil, nil, nil, index }
			done[index] = true
		end
		local bot = req[1] and SupplyContractBuyer and action == "submit" and tonumber(oid) and
			self:claimantFor(oid).kind == "bot"
		table.insert(bot and bots or pending, req)
	end
	for _, request in ipairs(bots) do table.insert(pending, request) end
	for _, request in ipairs(pending) do
		local requestId, action, orderId, oid, extra, index = table.unpack(request, 1, 6)
		if requestId ~= nil then
			done[index] = true
			if e:seenRequest(e:load(), requestId) then
				self:log(requestId .. " already handled, skipped")
			else
				local position = prefix()
				e:beginRequest(requestId, position)
				local r = self:handle(e, requestId, action, orderId, oid, extra)
				assert(not e.storageError, e.storageError)
				assert(e:finishRequest(requestId, position), "request position not saved")
				writeStringData("sc:result:" .. requestId, r.code or "")
				self:tell(oid, r)
				self:log(requestId .. " " .. tostring(action) .. " " .. tostring(orderId) .. " -> " .. tostring(r.code))
			end
		end
	end
	-- move the position past every line read (skipped and malformed lines included)
	local last = prefix()
	if e:load().queue.offset ~= last then
		e:beginRequest("_pos" .. last, last)
		assert(e:finishRequest("_pos" .. last, last), "request position not saved")
	end
	return #pending > 0
end

local function parseFlags(text)
	local flags = {}
	for name in (text or ""):gmatch("[%w%-]+") do
		if name == "goods-forfeit" then flags.goodsForfeit = true
		elseif name == "accept-missing" then flags.acceptMissing = true
		elseif name == "force" then flags.force = true end
	end
	return flags
end

local function parseChanges(text)
	local changes = {}
	for k, v in (text or ""):gmatch("([%a]+)=([%d%.]+)") do
		changes[k] = math.tointeger(tonumber(v)) or tonumber(v)
	end
	return changes
end

function SupplyContracts:handle(e, requestId, action, orderId, oid, extra)
	local ok, r = pcall(function()
		local kit = tostring(oid) == "0"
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
		elseif not kit then
			return { ok = false, code = "not_allowed", message = action .. " is a kit request" }
		elseif action == "cancel" then
			return e:cancel(orderId, "kit")
		elseif action == "create" then
			local tpl = SupplyContractTemplates[orderId]
			if tpl == nil then
				return { ok = false, code = "unknown_template", message = "no template " .. orderId }
			end
			return e:createOrder(tpl, "kit")
		elseif action == "amend" then
			return e:amend(orderId, parseChanges(extra and extra[1]), "kit")
		elseif action == "resolve" then
			extra = extra or {}
			return e:resolve(orderId, extra[1], extra[2], "kit:" .. requestId, parseFlags(extra[3]))
		end
		return { ok = false, code = "unknown_action", message = "unknown action " .. tostring(action) }
	end)
	if not ok then
		self:warn("request " .. requestId .. " failed: " .. tostring(r))
		return { ok = false, code = "error", message = "request interrupted. Check your journal before retrying" }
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
	return self:engine():owedFor(tostring(playerId))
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
	local reviews = {}
	local orders = e:listOrders()
	for _, v in ipairs(orders) do
		if v.review then
			table.insert(reviews, { orderId = v.orderId, reason = v.review.reason, proposed = v.review.proposed,
				decision = v.review.decision })
		end
	end
	local doc = {
		at = os.time(),
		schema = L.schema,
		ledgerId = L.ledgerId,
		boot = L.boot,
		seq = L.seq,
		accounts = L.accounts,
		orders = orders,
		reviews = reviews,
		queue = { offset = L.queue.offset },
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
