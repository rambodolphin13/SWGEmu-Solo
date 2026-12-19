-- Solo: supply contracts v2 (option A), settlement engine (G6 First Shared Contract).
-- Design: docs/businesses/SUPPLY-CONTRACTS-V2-DESIGN.md, sections 4-9 and 17 ([A-n] marks below).
-- Tests: docs/businesses/tests/supply_contracts_test.lua, supply_contracts_consistency_test.lua.
--
-- Plain Lua 5.3, no Core3 calls. Everything that touches the game goes through adapters, so the same code runs in
-- core3 (supply_contracts.lua binds them) and in the tests (doubles):
--
--   store   load() -> ledger table or nil          save(ledger) -> true | false, err    (atomic replace)
--   terms   read() -> terms.log text or nil         append(line) -> true | false, err    (append + fsync)
--   goods   online(cid) -> bool                     exists(cid) -> bool (the character object still exists)
--           items(cid) -> { {oid, template, count, conditionDamage}, ... }  (top level of the own inventory)
--           plan(cid, stampKey, stampValue, template, steps, verifyOnly) -> code, states       ([A-10])
--   wallet  proof(cid, key) -> string | nil         (reads CreditObject.supplyReceipts; works offline)
--           canReceive(cid, amount) -> bool
--           pay(cid, key, marker, net, stampKey, stampValue) -> bool   (compare-and-pay on the same record)
--   clock   now() -> epoch seconds
--
-- Rules (design §3): one writer (the worker tick); every game effect follows a saved intent; one delivery's debits,
-- proofs and payment happen in one task; evidence decides only when it allows one reading, everything else becomes
-- a durable review the owner resolves (swg supply report / resolve); nothing proven is forgotten; terms are
-- written to terms.log before the order and payments are computed from that line.

SupplyContractsCore = {} -- global: core3 includeFile drops return values
SupplyContractsCore.__index = SupplyContractsCore
SupplyContractsCore.SCHEMA = 3

local FINISHED = { settled = true, cancelled = true, expired = true }
local STATUS = { open = true, claimed = true, settling = true, held = true, review = true, settled = true,
	cancelled = true, expired = true }
-- Event types and whether they name an order (load checks both: §8 item 3).
local EVENTS = {
	funded = false, boot = false, income_claimed = false, request = false,
	order_created = true, amended = true, claimed = true, released = true, claim_lapsed = true,
	settle_started = true, settled = true, held = true, rolled_back = true, attempt_void = true, closing = true,
	cancelled = true, expired = true, owed_paid = true, replay = true, confirmed = true, review = true,
	decision = true, waiting = true,
}
local REVIEW_DECISIONS = { ["confirm-paid"] = true, pay = true, ["pay-partial"] = true, hold = true, reopen = true,
	["close-refund"] = true }

-- Helpers ------------------------------------------------------------------------------------------------------

local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local t = {}
	for k, x in pairs(v) do
		t[k] = copy(x)
	end
	return t
end
SupplyContractsCore.copy = copy

local function result(ok, code, message, extra)
	local r = extra or {}
	r.ok = ok
	r.code = code
	r.message = message
	return r
end

local function natural(n, limit)
	return math.type(n) == "integer" and n >= 0 and n <= (limit or 2000000000)
end

local function dense(list)
	assert(type(list) == "table", "missing list")
	local n = 0
	for i in pairs(list) do
		assert(natural(i) and i > 0, "invalid list index")
		n = n + 1
	end
	assert(n == #list, "sparse list")
	return n
end

local function cidOk(id)
	return type(id) == "string" and id:match("^[1-9]%d*$") ~= nil and math.type(tonumber(id)) == "integer"
end

-- 32-bit FNV-1a: a consistency check against writer bugs and hand edits, not a security boundary (§5).
local function fnv(s)
	local h = 2166136261
	for i = 1, #s do
		h = ((h ~ s:byte(i)) * 16777619) & 0xffffffff
	end
	return string.format("%08x", h)
end
SupplyContractsCore.fnv = fnv

-- The canonical terms string (§5). Fixed order; numbers in a fixed format.
local function canonical(o, v)
	return string.format("%s|%s|%s|%s|%d|%d|%d|%.17g|%d|%d", tostring(o.templateKey), tostring(o.issuer.account),
		tostring(o.goods.template), tostring(o.qualify.template), o.qualify.maxConditionDamage or 0, o.quantity,
		o.payout, o.feeRate, o.deadline, v)
end
SupplyContractsCore.canonical = canonical

-- terms.log: "<orderId>|<v>|<tag>|<canonical>". For each (orderId, v) the last line wins ([A-8]). Lines that do
-- not parse are residue of an interrupted append and never authorize anything.
function SupplyContractsCore.parseTerms(text)
	local map, residue = {}, 0
	for line in text:gmatch("([^\n]*)\n") do
		local id, v, tag, canon = line:match("^([%w_%-]+)|(%d+)|(%x%x%x%x%x%x%x%x)|(.*)$")
		if id and fnv(canon) == tag then
			map[id .. "#" .. v] = { tag = tag, canonical = canon }
		elseif line ~= "" then
			residue = residue + 1
		end
	end
	return map, residue
end

local function gross(o, units)
	if units == o.quantity then
		return o.payout
	end
	return o.payout * units // o.quantity
end

local function feeFor(o, g, partial)
	return partial and 0 or math.floor(g * o.feeRate)
end

function SupplyContractsCore.emptyLedger(ledgerId)
	return {
		schema = SupplyContractsCore.SCHEMA,
		ledgerId = ledgerId,
		boot = 0,
		seq = 0,           -- last event number
		nextOrder = 1,
		accounts = {},     -- name -> credits (funding sources and fee sinks)
		funded = 0,        -- credits ever funded (seed + fund): accounts + escrows add up to it (load check)
		orders = {},       -- orderId -> order
		income = {},       -- saleKey -> {source, amount, ref, at}   (anti-double-income registry)
		events = {},       -- append-only, newest last; trimmed to maxEvents
		claimants = {},    -- cid -> {boot, confirmed}  store check bookkeeping ([A-2])
		queue = { offset = 0, seen = {}, recent = {} }, -- request file position, handled request IDs ([A-12])
	}
end

-- Construction -------------------------------------------------------------------------------------------------

-- deps: { store, terms, goods, wallet, clock, config, log }
function SupplyContractsCore.new(deps)
	local self = setmetatable({}, SupplyContractsCore)
	self.store = deps.store
	self.terms = deps.terms
	self.goods = deps.goods
	self.wallet = deps.wallet
	self.clock = deps.clock or { now = os.time }
	self.config = deps.config or {}
	self.log = deps.log or function() end
	self.busy = {}
	return self
end

-- Validation ---------------------------------------------------------------------------------------------------

local function validatePlan(o, plan, units, seen)
	assert(dense(plan) > 0, "empty plan")
	local total = 0
	for _, p in ipairs(plan) do
		assert(math.type(p.oid) == "integer" and p.oid > 0 and not seen[p.oid], "invalid or duplicated item")
		seen[p.oid] = true
		assert(natural(p.before) and natural(p.after) and natural(p.take, units) and p.take > 0 and
			p.before - p.after == p.take and natural(p.damage or 0, o.qualify.maxConditionDamage or 0), "invalid debit")
		total = total + p.take
	end
	assert(total == units, "incomplete plan")
end

local COUNTED = { done = true, proof = true }
local STEP = { done = true, proof = true, refused = true, notrun = true }

-- Units an attempt counts: steps the native call reported changed or proven (same boot, recorded with the outcome).
local function attemptUnits(a)
	if a.outcome == nil or a.outcome == "void" then
		return 0
	end
	local n = 0
	for i, p in ipairs(a.plan) do
		if COUNTED[a.steps[i]] then n = n + p.take end
	end
	return n
end
SupplyContractsCore.attemptUnits = attemptUnits

local function countedUnits(o)
	local n = 0
	for _, a in ipairs(o.attempts) do n = n + attemptUnits(a) end
	return n
end

local function validateOrder(o, L)
	local e, status, rc = o.escrow, o.status, o.receipt
	assert(o.schema == SupplyContractsCore.SCHEMA and STATUS[status], "invalid order")
	assert(natural(o.payout) and o.payout > 0 and e.amount == o.payout and e.account == o.issuer.account and
		type(e.account) == "string" and type(o.feeRate) == "number" and o.feeRate >= 0 and o.feeRate <= 1 and
		natural(o.quantity) and o.quantity > 0 and natural(o.takenUnits, o.quantity) and
		type(o.goods.template) == "string" and o.goods.template == o.qualify.template and
		natural(o.qualify.maxConditionDamage or 0) and natural(o.deadline) and natural(o.pausedSeconds or 0) and
		type(o.terms) == "table" and natural(o.terms.v) and o.terms.v > 0 and
		type(o.terms.tag) == "string" and o.terms.tag:match("^%x%x%x%x%x%x%x%x$"), "invalid terms")
	for _, k in ipairs({ "remaining", "paid", "owed", "fee", "refunded" }) do
		assert(natural(e[k], e.amount), "invalid escrow " .. k)
	end
	assert(e.remaining + e.paid + e.owed + e.fee + e.refunded == e.amount, "escrow mismatch")
	-- Claimant identity before any branch (round 3).
	local c = o.claimant
	if c ~= nil then
		assert(type(c) == "table" and cidOk(c.id) and (c.kind == nil or c.kind == "player" or c.kind == "bot"),
			"invalid claimant")
	end
	if status == "claimed" or status == "settling" or status == "held" then
		assert(c ~= nil, "missing claimant")
	end
	dense(o.attempts)
	local running = false
	local seenAll = {}
	for i, a in ipairs(o.attempts) do
		assert(a.n == i and natural(a.boot, L.boot) and cidOk(a.claimantId) and a.v == o.terms.v and
			a.tag == o.terms.tag and natural(a.units, o.quantity) and a.units > 0, "invalid attempt")
		local seen = {}
		validatePlan(o, a.plan, a.units, seen)
		if a.confirmedBoot ~= nil then
			assert(a.outcome and natural(a.confirmedBoot, L.boot) and
				a.confirmedBoot >= a.outcomeBoot, "invalid attempt confirmation")
		end
		for oid in pairs(seen) do seenAll[oid] = (seenAll[oid] or 0) + 1 end
		if a.outcome == nil then
			assert(i == #o.attempts and (status == "settling" or status == "review"), "unfinished attempt")
			running = true
		else
			assert(a.outcome == "done" or a.outcome == "refused" or a.outcome == "partial" or a.outcome == "void",
				"invalid outcome")
			assert(natural(a.outcomeBoot, L.boot) and dense(a.steps) == #a.plan, "invalid outcome record")
			for _, s in ipairs(a.steps) do assert(STEP[s], "invalid step state") end
		end
		-- every counted attempt belongs to the current claimant (held, settled)
		if attemptUnits(a) > 0 and (status == "held" or status == "settling") then
			assert(c and a.claimantId == c.id, "attempt claimant mismatch")
		end
	end
	assert(status ~= "settling" or running, "settling without an attempt")
	assert(o.takenUnits == countedUnits(o), "taken units disagree with attempts")
	if o.closing ~= nil then
		assert(status == "held" or status == "review", "invalid close")
		assert(o.closing.reason == "expired" or o.closing.reason == "cancelled", "invalid close reason")
	end
	if status == "review" then
		assert(type(o.review) == "table" and type(o.review.reason) == "string" and STATUS[o.review.from],
			"invalid review")
		if o.review.decision ~= nil then
			assert(REVIEW_DECISIONS[o.review.decision.kind], "invalid decision")
		end
	else
		assert(o.review == nil, "review record outside review")
	end
	if status == "held" then
		assert(o.takenUnits > 0 and o.takenUnits < o.quantity, "invalid held units")
	elseif status == "open" or status == "claimed" or status == "settling" then
		assert(o.takenUnits < o.quantity and (status ~= "open" or o.takenUnits == 0), "invalid units")
	end
	if o.confirmedBoot ~= nil then
		assert(rc and rc.payoutState == "paid" and natural(o.confirmedBoot, L.boot)
			and o.confirmedBoot >= (rc.paidBoot or rc.boot)
			and (rc.resolvedBy or o.confirmedBoot > (rc.paidBoot or rc.boot)), "invalid receipt confirmation")
	end
	if rc and rc.paidBoot ~= nil then
		assert(rc.payoutState == "paid" and natural(rc.paidBoot, L.boot) and rc.paidBoot >= rc.boot,
			"invalid payment boot")
	end
	if rc == nil then
		assert(not (status == "settled") and (o.takenUnits < o.quantity or status == "review"), "missing receipt")
		local closed = status == "cancelled" or status == "expired"
		assert(e.paid == 0 and e.owed == 0 and e.fee == 0 and
			e.remaining == (closed and 0 or e.amount) and e.refunded == (closed and e.amount or 0),
			"invalid remaining escrow")
		assert(not closed or o.takenUnits == 0, "closed order lost its units")
		return
	end
	-- receipt: payment recomputed from the terms (checked against terms.log at load)
	local partial = rc.receiptId == o.orderId .. "-p1"
	assert(partial or rc.receiptId == o.orderId .. "-r1", "invalid receipt id")
	local g = gross(o, rc.units)
	local fee = feeFor(o, g, partial)
	assert(rc.orderId == o.orderId and cidOk(rc.claimantId) and rc.template == o.goods.template and
		rc.units == o.takenUnits and natural(rc.boot, L.boot) and natural(rc.seq, L.seq) and
		rc.gross == g and rc.fee == fee and rc.net == g - fee and
		(partial == (rc.partial == true)) and
		((partial and rc.units < o.quantity and rc.units > 0) or (not partial and rc.units == o.quantity)),
		"payment authorization mismatch")
	assert((rc.payoutState == "paid" and e.paid == rc.net and e.owed == 0) or
		(rc.payoutState == "owed" and e.owed == rc.net and e.paid == 0), "receipt disagrees with escrow")
	assert(e.remaining == 0 and e.fee == fee and e.refunded == e.amount - g, "receipt disagrees with escrow")
	if status ~= "review" then
		assert((partial and (status == "cancelled" or status == "expired") and rc.closedBy == status) or
			(not partial and status == "settled"), "receipt disagrees with status")
	end
	for _, a in ipairs(o.attempts) do
		if attemptUnits(a) > 0 then
			assert(a.claimantId == rc.claimantId, "receipt claimant mismatch")
		end
	end
end

function SupplyContractsCore:termsMap()
	assert(self.terms, "terms log adapter missing")
	local text = self.terms.read()
	assert(text, "terms.log missing: restore the matched backup")
	return SupplyContractsCore.parseTerms(text)
end

function SupplyContractsCore:load()
	assert(not self.storageError, self.storageError)
	local L = self.store.load()
	assert(L, "supply ledger missing: restore the matched backup or explicitly provision a new world")
	assert(L.schema == SupplyContractsCore.SCHEMA, "unsupported supply ledger schema")
	assert(type(L.ledgerId) == "string" and L.ledgerId:match("^" .. string.rep("%x", 16) .. "$"), "invalid ledgerId")
	for _, k in ipairs({ "boot", "seq", "nextOrder", "funded" }) do
		assert(natural(L[k]), "invalid " .. k)
	end
	for _, k in ipairs({ "accounts", "orders", "events", "income", "claimants", "queue" }) do
		assert(type(L[k]) == "table", "missing ledger " .. k)
	end
	assert(natural(L.queue.offset, 2^52) and type(L.queue.seen) == "table" and type(L.queue.recent) == "table",
		"invalid queue")
	assert(L.downtimeAbsorbed == nil or natural(L.downtimeAbsorbed, 2^52), "invalid downtimeAbsorbed")
	local count = 0
	for id, o in pairs(L.orders) do
		local num = type(id) == "string" and tonumber(id:match("%-(%d+)$"))
		assert(num and num > 0 and num < L.nextOrder and type(o) == "table" and o.orderId == id and
			id == string.format("%s-%05d", self.config.orderPrefix or "sc", num), "invalid order sequence")
		count = count + 1
	end
	assert(count + 1 == L.nextOrder, "missing ledger orders")
	local n = dense(L.events)
	assert(n <= L.seq and (n > 0 or L.seq == 0), "missing ledger events")
	local first = L.seq - n + 1
	for i, ev in ipairs(L.events) do
		assert(ev.seq == first + i - 1, "invalid event sequence")
		local named = EVENTS[ev.type]
		assert(named ~= nil, "unknown event type at seq " .. tostring(ev.seq))
		if named then
			assert(type(ev.orderId) == "string" and L.orders[ev.orderId] ~= nil,
				"event " .. ev.seq .. " names an unknown order")
		end
		if ev.type == "settled" then
			local r = L.orders[ev.orderId].receipt
			assert(type(r) == "table" and r.receiptId == ev.receiptId and r.claimantId == ev.claimantId and
				r.net == ev.net and r.fee == ev.fee and r.units == ev.units,
				"settled event " .. ev.seq .. " does not match its receipt")
		end
	end
	-- Every receipt names the event that reported it; inside the window that event must still say so (§8).
	for id, o in pairs(L.orders) do
		local r = o.receipt
		if r ~= nil then
			assert(natural(r.seq) and r.seq <= L.seq, "receipt without event seq: " .. id)
			if r.seq >= first then
				local ev = L.events[r.seq - first + 1]
				assert(ev and ev.orderId == id and ev.receiptId == r.receiptId and
					(ev.type == "settled" or ev.type == "cancelled" or ev.type == "expired"),
					"event " .. r.seq .. " no longer reports receipt " .. tostring(r.receiptId))
			end
		end
	end
	for account, amount in pairs(L.accounts) do
		assert(type(account) == "string" and natural(amount), "invalid account")
	end
	for cid, st in pairs(L.claimants) do
		assert(cidOk(cid) and type(st) == "table" and natural(st.boot, L.boot) and
			(st.confirmed == nil or natural(st.confirmed, L.boot)), "invalid claimant record")
	end
	local ok, errors = SupplyContractsCore.audit(L)
	assert(ok, table.concat(errors, ", "))
	-- Conservation (drill B-tamper): every funded credit is in an account, still in an escrow, or paid/owed out.
	-- Fees and refunds go back into accounts, so accounts + (amount - fee - refunded) over all orders = funded.
	local held = 0
	for _, amount in pairs(L.accounts) do held = held + amount end
	for _, o in pairs(L.orders) do held = held + o.escrow.amount - o.escrow.fee - o.escrow.refunded end
	assert(held == L.funded, "accounts and escrows hold " .. held .. ", funded total is " .. L.funded ..
		" (hand-edited ledger?)")
	-- Terms (T3): each order's fields must equal its terms.log line for the version it records.
	local map = self:termsMap()
	for id, o in pairs(L.orders) do
		local line = map[id .. "#" .. o.terms.v]
		assert(line ~= nil, "terms.log has no line for " .. id .. " v" .. o.terms.v)
		assert(line.tag == o.terms.tag and line.canonical == canonical(o, o.terms.v),
			"order " .. id .. " differs from its terms.log line (hand-edited ledger?)")
	end
	-- Term events still in the window repeat their terms.log line: readers show them as history, so a hand edit of
	-- one is refused like an edit of the order itself (§17, drill B-tamper).
	for _, ev in ipairs(L.events) do
		if ev.type == "order_created" or ev.type == "amended" then
			local v = ev.type == "amended" and ev.v or 1
			local line = map[ev.orderId .. "#" .. tostring(v)]
			local f = {}
			for x in ((line and line.canonical or "") .. "|"):gmatch("([^|]*)|") do f[#f + 1] = x end
			assert(line ~= nil and line.tag == ev.tag and #f >= 5 and math.tointeger(tonumber(f[#f - 4])) == ev.quantity
				and math.tointeger(tonumber(f[#f - 3])) == ev.payout,
				"event " .. tostring(ev.seq) .. " differs from terms.log (hand-edited ledger?)")
		end
	end
	return L
end

-- Requests ([A-12]): the first save after a request records it, so a replay after a crash is recognised.
local function noteRequest(L, req)
	if req and not L.queue.seen[req.id] then
		L.queue.seen[req.id] = true
		table.insert(L.queue.recent, req.id)
		while #L.queue.recent > 200 do
			L.queue.seen[table.remove(L.queue.recent, 1)] = nil
		end
	end
	if req then
		L.queue.offset = req.offset
	end
end

function SupplyContractsCore:save(L)
	if self.request then
		noteRequest(L, self.request)
		self.request = nil
	end
	local ok, err = self.store.save(L)
	if not ok then
		self.storageError = err or "ledger save failed"
		self.log("ledger save failed: " .. tostring(err))
	end
	return ok, err
end

function SupplyContractsCore:event(L, kind, o, data)
	assert(EVENTS[kind] ~= nil, "unknown event " .. kind)
	L.seq = L.seq + 1
	local e = data or {}
	e.seq = L.seq
	e.at = self.clock.now()
	e.type = kind
	if o ~= nil then
		e.orderId = o.orderId
	end
	table.insert(L.events, e)
	local maxEvents = self.config.maxEvents or 500
	while #L.events > maxEvents do
		table.remove(L.events, 1)
	end
	return e
end

local function history(o, now, what, by)
	o.history = o.history or {}
	table.insert(o.history, { at = now, what = what, by = by })
end

function SupplyContractsCore:startBoot(seedAccounts)
	local L = self:load()
	if L.boot == 0 and seedAccounts then
		assert(L.seq == 0 and not next(L.accounts), "refusing to seed a nonempty ledger")
		for account, amount in pairs(seedAccounts) do
			assert(math.type(amount) == "integer" and amount > 0, "invalid seed")
			L.accounts[account] = amount
			L.funded = L.funded + amount
			self:event(L, "funded", nil, { account = account, amount = amount, note = "seed" })
		end
	end
	L.boot = L.boot + 1
	self:event(L, "boot", nil, { boot = L.boot })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", "ledger save failed: " .. tostring(err))
	end
	self.bootId = L.boot
	return result(true, "ok", "boot " .. L.boot, { boot = L.boot })
end

function SupplyContractsCore:currentBoot(L)
	return self.bootId or L.boot
end

-- Offline time (goal 11 decision 2, owner 2026-12-18): while the server is stopped, order deadlines, claims and the
-- bots' grace day pause. `total` is the downtime clock's total stopped seconds (getServerDowntime). The ledger keeps
-- what it has absorbed (total + 1; nil = never synced, so the first call only syncs) and saves it with the shift, so
-- a crash can neither shift twice nor lose a shift. A total below the absorbed value (an older clock database) shifts
-- nothing and resyncs. The deadline is part of the signed terms and never changes here: the pause goes into
-- o.pausedSeconds, which dueAt adds. Claims are not terms and move directly.
local PAUSES = { open = true, claimed = true, held = true, settling = true, review = true }

function SupplyContractsCore.dueAt(o)
	return o.deadline + (o.pausedSeconds or 0)
end

function SupplyContractsCore:absorbDowntime(total)
	if not natural(total, 2^52 - 2) then
		return result(false, "bad_total", "downtime total must be a whole number of seconds")
	end
	local L = self:load()
	local absorbed = L.downtimeAbsorbed
	if absorbed == total + 1 then
		return result(true, "ok", "nothing to absorb", { paused = 0, orders = 0 })
	end
	local owed = (absorbed ~= nil and total + 1 > absorbed) and total + 1 - absorbed or 0
	local n = 0
	if owed > 0 then
		local now = self.clock.now()
		for _, o in pairs(L.orders) do
			if PAUSES[o.status] then
				o.pausedSeconds = (o.pausedSeconds or 0) + owed
				if o.claimExpiresAt ~= nil then
					o.claimExpiresAt = o.claimExpiresAt + owed
				end
				history(o, now, "paused " .. owed .. " s (server stopped)", "downtime")
				n = n + 1
			end
		end
	end
	L.downtimeAbsorbed = total + 1
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", "ledger save failed: " .. tostring(err))
	end
	return result(true, "ok", absorbed == nil and "downtime clock synced" or ("paused " .. n .. " order(s) " .. owed .. " s"),
		{ paused = owed, orders = n })
end

-- Request bookkeeping: called by the worker before handling a request line, and after it if nothing was saved.
function SupplyContractsCore:beginRequest(id, offset)
	self.request = { id = id, offset = offset }
end

function SupplyContractsCore:seenRequest(L, id)
	return L.queue.seen[id] == true
end

function SupplyContractsCore:finishRequest(id, offset)
	if self.request == nil then return true end
	local L = self:load()
	self.request = { id = id, offset = offset }
	return self:save(L)
end

-- Funding ------------------------------------------------------------------------------------------------------

function SupplyContractsCore:fund(account, amount, note)
	if math.type(amount) ~= "integer" or amount <= 0 then
		return result(false, "bad_amount", "amount must be a positive whole number")
	end
	local L = self:load()
	L.accounts[account] = (L.accounts[account] or 0) + amount
	L.funded = L.funded + amount
	self:event(L, "funded", nil, { account = account, amount = amount, note = note })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "funded", { balance = L.accounts[account] })
end

-- Orders -------------------------------------------------------------------------------------------------------

local function termsLine(o, v)
	local canon = canonical(o, v)
	assert(not canon:find("\n", 1, true), "terms contain a line break")
	local tag = fnv(canon)
	return string.format("%s|%d|%s|%s\n", o.orderId, v, tag, canon), tag
end

function SupplyContractsCore:appendTerms(o, v)
	local line, tag = termsLine(o, v)
	local ok, err = self.terms.append(line)
	if not ok then
		return nil, err or "terms.log append failed"
	end
	return tag
end

-- spec: { key, issuer = {kind, id, name, account}, destination, goods = {kind, template, label}, quantity,
--         qualify = {template, maxConditionDamage}, payout, feeRate, durationHours, contact, nextJob }
function SupplyContractsCore:createOrder(spec, by)
	if type(spec) ~= "table" or math.type(spec.quantity) ~= "integer" or spec.quantity < 1 then
		return result(false, "bad_order", "quantity must be a positive whole number")
	end
	if math.type(spec.payout) ~= "integer" or spec.payout < 1 then
		return result(false, "bad_order", "payout must be a positive whole number")
	end
	if spec.qualify == nil or spec.qualify.template == nil then
		return result(false, "bad_order", "qualify.template is required")
	end
	local account = spec.issuer and spec.issuer.account
	if account == nil then
		return result(false, "bad_order", "issuer.account is required")
	end

	local L = self:load()
	if (L.accounts[account] or 0) < spec.payout then
		return result(false, "unfunded", "account " .. account .. " has " .. (L.accounts[account] or 0) .. ", order needs " .. spec.payout)
	end

	local now = self.clock.now()
	local prefix = self.config.orderPrefix or "sc"
	local orderId = string.format("%s-%05d", prefix, L.nextOrder)
	local qualify = copy(spec.qualify)
	qualify.maxConditionDamage = qualify.maxConditionDamage or 0
	local o = {
		orderId = orderId,
		schema = SupplyContractsCore.SCHEMA,
		templateKey = spec.key,
		issuer = copy(spec.issuer),
		destination = copy(spec.destination),
		contact = copy(spec.contact),
		goods = copy(spec.goods),
		quantity = spec.quantity,
		qualify = qualify,
		payout = spec.payout,
		feeRate = spec.feeRate or 0,
		createdAt = now,
		deadline = now + math.floor((spec.durationHours or 72) * 3600),
		status = "open",
		takenUnits = 0,
		attempts = {},
		escrow = { account = account, amount = spec.payout, remaining = spec.payout, paid = 0, owed = 0, fee = 0, refunded = 0 },
		nextJob = copy(spec.nextJob),
		supersedes = spec.supersedes,
		requests = {},
	}
	-- terms.log first (T1/T3): a crash between the two leaves an unused line that no order refers to ([A-8]).
	local tag, err = self:appendTerms(o, 1)
	if not tag then
		return result(false, "store_error", "terms not written, no order created: " .. tostring(err))
	end
	o.terms = { v = 1, tag = tag }
	L.nextOrder = L.nextOrder + 1
	L.accounts[account] = L.accounts[account] - spec.payout
	history(o, now, "created", by)
	L.orders[orderId] = o
	self:event(L, "order_created", o, { payout = o.payout, quantity = o.quantity, tag = tag })

	local ok, serr = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(serr))
	end
	return result(true, "ok", "order " .. orderId .. " created", { orderId = orderId, order = copy(o) })
end

-- [A-8] Term amendment: only an open order with no claimant and no attempt. changes: quantity, payout, feeRate,
-- maxConditionDamage, deadline (absolute epoch seconds).
function SupplyContractsCore:amend(orderId, changes, by)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	if o.status ~= "open" or o.claimant ~= nil or #o.attempts > 0 then
		return result(false, "not_amendable", "only an open order with no claim and no delivery attempt can change terms")
	end
	local new = copy(o)
	for k, v in pairs(changes or {}) do
		if math.type(v) ~= "integer" and not (k == "feeRate" and type(v) == "number") then
			return result(false, "bad_order", k .. " must be a number")
		end
		if k == "quantity" or k == "payout" or k == "deadline" or k == "feeRate" then
			new[k] = v
		elseif k == "maxConditionDamage" then
			new.qualify.maxConditionDamage = v
		else
			return result(false, "bad_order", "cannot change " .. tostring(k))
		end
	end
	if not natural(new.quantity) or new.quantity < 1 or not natural(new.payout) or new.payout < 1
		or not (new.feeRate >= 0 and new.feeRate <= 1) or not natural(new.qualify.maxConditionDamage)
		or not natural(new.deadline) or new.deadline <= self.clock.now() then
		return result(false, "bad_order", "invalid terms")
	end
	local delta = new.payout - o.payout
	if delta > 0 and (L.accounts[o.escrow.account] or 0) < delta then
		return result(false, "unfunded", "account " .. o.escrow.account .. " cannot fund the higher payout")
	end
	local v = o.terms.v + 1
	local tag, err = self:appendTerms(new, v)
	if not tag then
		return result(false, "store_error", "terms not written, order unchanged: " .. tostring(err))
	end
	if new.deadline ~= o.deadline then
		o.pausedSeconds = nil -- a new deadline is set from now on; earlier stops no longer extend it
	end
	o.quantity, o.payout, o.feeRate, o.deadline = new.quantity, new.payout, new.feeRate, new.deadline
	o.qualify.maxConditionDamage = new.qualify.maxConditionDamage
	o.terms = { v = v, tag = tag }
	L.accounts[o.escrow.account] = L.accounts[o.escrow.account] - delta
	o.escrow.amount, o.escrow.remaining = o.payout, o.payout
	history(o, self.clock.now(), "amended v" .. v, by)
	self:event(L, "amended", o, { v = v, tag = tag, payout = o.payout, quantity = o.quantity })
	local ok, serr = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(serr))
	end
	return result(true, "ok", "order " .. orderId .. " now v" .. v, { order = copy(o) })
end

local function claimActive(o, now)
	return o.claimant ~= nil and (o.status == "held" or o.status == "settling" or o.status == "review"
		or (o.claimExpiresAt or 0) > now)
end

function SupplyContractsCore:claim(orderId, claimant)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	local now = self.clock.now()
	if self:expireOne(L, o, now) then
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
	end
	local r = self:closedResult(o, claimant.id)
	if r ~= nil then
		return r
	end
	if o.status == "settling" or o.status == "review" or o.closing then
		return result(false, "in_progress", "a delivery for this order is being settled or checked")
	end
	if claimActive(o, now) and tostring(o.claimant.id) ~= tostring(claimant.id) then
		return result(false, "claimed_by_other", "claimed by " .. tostring(o.claimant.name))
	end
	if o.status ~= "held" then
		o.status = "claimed"
		o.claimant = copy(claimant)
	end
	o.claimExpiresAt = now + (self.config.claimMinutes or 30) * 60
	history(o, now, "claimed", claimant.id)
	self:event(L, "claimed", o, { claimantId = claimant.id, kind = claimant.kind })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "claimed", { order = copy(o) })
end

function SupplyContractsCore:release(orderId, claimantId)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	if o.status ~= "claimed" or o.claimant == nil or tostring(o.claimant.id) ~= tostring(claimantId) then
		return result(false, "not_claimant", "you do not hold this order")
	end
	o.status = "open"
	o.claimant = nil
	o.claimExpiresAt = nil
	history(o, self.clock.now(), "released", claimantId)
	self:event(L, "released", o, { claimantId = claimantId })
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return result(true, "ok", "released")
end

function SupplyContractsCore:closedResult(o, claimantId)
	if o.status == "settled" then
		if o.receipt ~= nil and tostring(o.receipt.claimantId) == tostring(claimantId) then
			local message = o.receipt.payoutState == "owed" and "this delivery is still owed" or "this delivery was already paid"
			return result(true, "already_settled", message, { receipt = copy(o.receipt), duplicate = true })
		end
		return result(false, "taken", "another supplier filled this order")
	elseif o.status == "cancelled" then
		return result(false, "cancelled", "the order was cancelled")
	elseif o.status == "expired" then
		return result(false, "expired", "the order expired")
	end
	return nil
end

-- Anti-double-income ---------------------------------------------------------------------------------------------

function SupplyContractsCore:claimIncome(saleKey, source, amount, ref)
	local L = self:load()
	local cur = L.income[saleKey]
	if cur ~= nil then
		if cur.source == source and cur.ref == ref then
			return result(true, "already_claimed", "same claim", { claim = copy(cur) })
		end
		return result(false, "income_taken", "sale " .. saleKey .. " already earned by " .. cur.source, { claim = copy(cur) })
	end
	L.income[saleKey] = { source = source, amount = amount, ref = ref, at = self.clock.now() }
	self:event(L, "income_claimed", nil, { saleKey = saleKey, source = source, amount = amount })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "claimed", { claim = copy(L.income[saleKey]) })
end

-- Goods --------------------------------------------------------------------------------------------------------

function SupplyContractsCore:qualifyItems(o, items, exclude)
	local q = o.qualify
	local ok, rejected, okUnits, rejectedUnits = {}, {}, 0, 0
	for _, it in ipairs(items) do
		if it.template == q.template and not (exclude and exclude[tostring(it.oid)]) then
			local n = it.count or 1
			if n < 1 then
				n = 1
			end
			local damage = it.conditionDamage or 0
			if damage > (q.maxConditionDamage or 0) then
				table.insert(rejected, it)
				rejectedUnits = rejectedUnits + n
			else
				table.insert(ok, { oid = it.oid, count = n, damage = damage })
				okUnits = okUnits + n
			end
		end
	end
	table.sort(ok, function(a, b) return tostring(a.oid) < tostring(b.oid) end)
	return ok, okUnits, rejected, rejectedUnits
end

local function makePlan(eligible, need)
	local plan, left = {}, need
	for _, it in ipairs(eligible) do
		if left <= 0 then
			break
		end
		local take = math.min(it.count, left)
		table.insert(plan, { oid = it.oid, damage = it.damage, before = it.count, take = take, after = it.count - take })
		left = left - take
	end
	return plan
end

-- [A-9] OIDs no other order may plan: every attempt of an order that is settling, held, closing or in review,
-- and of every receipt that is owed or not yet confirmed after an earlier boot.
function SupplyContractsCore:reserved(L, except)
	local ids = {}
	local boot = self:currentBoot(L)
	for id, o in pairs(L.orders) do
		local hold = o.status == "settling" or o.status == "held" or o.status == "review" or o.closing ~= nil
		local rc = o.receipt
		if rc and (rc.payoutState == "owed" or (o.confirmedBoot ~= boot and (rc.paidBoot or rc.boot) ~= boot)) then
			hold = true
		end
		if hold and id ~= except then
			for _, a in ipairs(o.attempts) do
				if a.outcome ~= "void" then
					for _, p in ipairs(a.plan) do ids[tostring(p.oid)] = true end
				end
			end
		end
	end
	return ids
end

-- Proof store ([A-1], [A-2]) ------------------------------------------------------------------------------------

function SupplyContractsCore:stampKey(L) return L.ledgerId .. "/stamp" end
function SupplyContractsCore:payKey(L, o) return L.ledgerId .. "/" .. o.orderId .. "/pay" end
function SupplyContractsCore:proofKey(L, o, a, p) return L.ledgerId .. "/" .. o.orderId .. "/a" .. a.n .. "/" .. p.oid end
local function marker(o, receiptId, net)
	return receiptId .. "#" .. o.terms.v .. "#" .. o.terms.tag .. "#" .. net
end
SupplyContractsCore.marker = marker

-- attest(cid): "new" | "ok" | "lost" | "unproven" (table in §17 [A-2]). Marks a stamp confirmed in a later boot.
function SupplyContractsCore:attest(L, cid)
	local st = L.claimants[cid]
	local v = self.wallet.proof(cid, self:stampKey(L))
	local boot = self:currentBoot(L)
	if v == L.ledgerId then
		if st and not st.confirmed and st.boot < boot then
			st.confirmed = boot
			self.dirty = true
		end
		return "ok"
	end
	if v ~= nil or (st and st.confirmed) then
		return "lost"
	end
	if st == nil or st.boot == boot then
		return "new"
	end
	return "unproven"
end

-- The native plan for one attempt (only the steps listed, default all).
function SupplyContractsCore:nativePlan(L, o, a, verifyOnly, which)
	local plan = {}
	local index = {}
	for i, p in ipairs(a.plan) do
		if which == nil or which[i] then
			table.insert(plan, { key = self:proofKey(L, o, a, p), oid = p.oid, damage = p.damage or 0,
				before = p.before, after = p.after })
			table.insert(index, i)
		end
	end
	local code, states = self.goods.plan(a.claimantId, self:stampKey(L), L.ledgerId, o.qualify.template, plan,
		verifyOnly)
	local out = {}
	for j, i in ipairs(index) do out[i] = states and states[j] end
	return code, out
end

-- Proof read of every step of the given attempts (offline-capable). Returns present, absent, mismatch counts and
-- per-attempt step proof flags.
function SupplyContractsCore:readProofs(L, o, attempts)
	local present, absent, mismatch = 0, 0, 0
	local flags = {}
	for _, a in ipairs(attempts) do
		flags[a.n] = {}
		for i, p in ipairs(a.plan) do
			if a.outcome == nil or COUNTED[a.steps[i]] then
				local v = self.wallet.proof(a.claimantId, self:proofKey(L, o, a, p))
				if v == nil then
					absent = absent + 1
					flags[a.n][i] = "absent"
				elseif v == p.before .. "/" .. p.after then
					present = present + 1
					flags[a.n][i] = "proof"
				else
					mismatch = mismatch + 1
					flags[a.n][i] = "mismatch"
				end
			end
		end
	end
	return present, absent, mismatch, flags
end

-- [A-3] A step with no proof counts as not taken only under these readings.
local function notTaken(state, p, att)
	return state == "before" and (att == "ok" or (att == "unproven" and p.after == 0))
end

-- Review -------------------------------------------------------------------------------------------------------

local PROPOSALS = {
	INCONSISTENT = { "confirm-paid", "pay", "close-refund" },
	FOREIGN_MARKER = { "confirm-paid", "close-refund" },
	STORE_LOST = { "confirm-paid", "pay", "pay-partial", "hold", "reopen", "close-refund" },
	UNPROVEN_ABSENT = { "reopen", "close-refund", "pay" },
	UNPROVEN_PARTIAL = { "confirm-paid", "pay", "reopen", "close-refund" },
	PARTIAL_STUCK = { "hold", "pay-partial", "close-refund" },
	ROLLED_BACK = { "confirm-paid", "pay", "reopen", "close-refund" },
	CLAIMANT_GONE = { "pay-partial", "reopen", "close-refund", "confirm-paid" },
	TERMS_CHANGED = { "reopen", "close-refund" },
	WORLD_AHEAD = { "close-refund" },
}

-- Decisions that can apply in the order's state (applyDecision refuses the rest): with a receipt only the payment
-- can be confirmed or made; with no unfinished attempt (a held order) the counted units are held, paid pro rata,
-- or given up; with an unfinished attempt the reason's own list.
local function proposalsFor(o, reason)
	local base = PROPOSALS[reason] or { "close-refund" }
	if reason == "WORLD_AHEAD" then return copy(base) end
	local last = o.attempts[#o.attempts]
	local running = last ~= nil and last.outcome == nil
	local list = {}
	if o.receipt then
		list = { "confirm-paid", "pay" }
	elseif not running then
		list = { "hold", "pay-partial", "reopen", "close-refund" }
	else
		list = copy(base)
	end
	return list
end
SupplyContractsCore.proposalsFor = proposalsFor

function SupplyContractsCore:toReview(L, o, reason, evidence)
	if o.status == "review" then
		return result(false, "in_review", "held for review: " .. o.review.reason)
	end
	local now = self.clock.now()
	o.review = { reason = reason, from = o.status, openedAt = now, boot = self:currentBoot(L),
		attempt = #o.attempts, evidence = evidence or {}, proposed = proposalsFor(o, reason) }
	o.status = "review"
	history(o, now, "review " .. reason, "worker")
	self:event(L, "review", o, { reason = reason })
	self.log("REVIEW " .. o.orderId .. " " .. reason)
	if reason == "STORE_LOST" then
		local cid = o.claimant and o.claimant.id or (o.receipt and o.receipt.claimantId)
		if cid then self:freeze(L, cid, o.orderId) end
	end
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return result(false, "in_review", "held for review: the kitchen will check your delivery")
end

-- D2: every unresolved order of a claimant whose store was lost goes to review (no effects, ledger only).
function SupplyContractsCore:freeze(L, cid, except)
	for id, o in pairs(L.orders) do
		if id ~= except and o.status ~= "review" then
			local mine = (o.claimant and o.claimant.id == cid) or (o.receipt and o.receipt.claimantId == cid)
			local open = o.status == "settling" or o.status == "held" or
				(o.receipt and (o.receipt.payoutState == "owed" or not o.confirmedBoot))
			if mine and open then
				o.review = { reason = "STORE_LOST", from = o.status, openedAt = self.clock.now(),
					boot = self:currentBoot(L), attempt = #o.attempts, evidence = { claimant = cid },
					proposed = proposalsFor(o, "STORE_LOST") }
				o.status = "review"
				self:event(L, "review", o, { reason = "STORE_LOST" })
				self.log("REVIEW " .. id .. " STORE_LOST")
			end
		end
	end
end

function SupplyContractsCore:frozen(L, cid)
	for _, o in pairs(L.orders) do
		if o.status == "review" and o.review.reason == "STORE_LOST" then
			local who = (o.claimant and o.claimant.id) or (o.receipt and o.receipt.claimantId)
			if who == cid then return true end
		end
	end
	return false
end

-- Settlement ---------------------------------------------------------------------------------------------------

local function waitResult(why)
	return result(false, "pending", why or "delivery will finish when the supplier is online")
end

function SupplyContractsCore:submit(orderId, claimant, requestId)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	local now = self.clock.now()
	if self.busy[orderId] then
		return result(false, "in_progress", "a delivery for this order is being settled")
	end
	if self:expireOne(L, o, now) then
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
	end
	local closed = self:closedResult(o, claimant.id)
	if closed ~= nil then
		return closed
	end
	if o.status == "review" then
		return result(false, "in_review", "held for review: the kitchen will check your delivery")
	end
	if o.status == "settling" then
		if o.attempts[#o.attempts].claimantId ~= tostring(claimant.id) then
			return result(false, "in_progress", "another supplier's delivery is being settled")
		end
		return self:drive(L, o)
	end
	if o.closing then
		return result(false, "closing", "the order is closing")
	end
	if claimActive(o, now) and tostring(o.claimant.id) ~= tostring(claimant.id) then
		return result(false, "claimed_by_other", "claimed by " .. tostring(o.claimant.name))
	end
	local cid = tostring(claimant.id)
	if self:frozen(L, cid) then
		return result(false, "pending_review", "an earlier delivery is held for review")
	end
	if not self.goods.online(cid) then
		return result(false, "offline", "claimant is not online")
	end
	if requestId and o.requests[requestId] then
		return result(false, "already_processed", "goods changed. Review the remainder before submitting a new delivery")
	end
	-- [A-14] No new attempt while the claimant's world already holds this order's payment marker. A marker can only
	-- predate a ledger that recorded its attempt, so the world is ahead of the ledger (the ledger rolled back alone,
	-- or a mismatched restore: drill M2). Taking goods now would settle against that old marker and pay nothing.
	local prior = self.wallet.payee(self:payKey(L, o))
	if prior and prior ~= cid then
		return self:toReview(L, o, "WORLD_AHEAD", { previousPayee = prior })
	end
	local stale = self.wallet.proof(cid, self:payKey(L, o))
	if stale ~= nil then
		return self:toReview(L, o, "WORLD_AHEAD", { marker = stale })
	end
	if o.status == "held" then
		local r = self:checkHeld(L, o)
		if r ~= nil then return r end
	end

	local need = o.quantity - o.takenUnits
	local eligible, have, _, rejectedUnits = self:qualifyItems(o, self.goods.items(cid), self:reserved(L, orderId))
	if have < need then
		if self.dirty then self.dirty = nil; self:save(L) end
		if rejectedUnits > 0 then
			return result(false, "wrong_quality", string.format("%d of your %d %s do not meet the order (need %d good ones)",
				rejectedUnits, have + rejectedUnits, o.goods.label or "items", need), { have = have, need = need, rejected = rejectedUnits })
		end
		return result(false, "insufficient_stock", string.format("you have %d of %d %s", have, need, o.goods.label or "items"),
			{ have = have, need = need })
	end
	local g = o.payout
	local net = g - feeFor(o, g, false)
	if not self.wallet.canReceive(cid, net) then
		if self.dirty then self.dirty = nil; self:save(L) end
		return result(false, "wallet_full", "your bank cannot take " .. net .. " more credits; nothing was taken")
	end

	-- write-ahead intent (attempt n), the store-check intent ([A-2]) and the reservation in one save
	local a = {
		n = #o.attempts + 1, boot = self:currentBoot(L), startedAt = now, claimantId = cid,
		claimantName = claimant.name, claimantKind = claimant.kind or "player", requestId = requestId,
		v = o.terms.v, tag = o.terms.tag, units = need, plan = makePlan(eligible, need),
	}
	table.insert(o.attempts, a)
	L.claimants[cid] = L.claimants[cid] or { boot = self:currentBoot(L) }
	o.status = "settling"
	if o.claimant == nil or o.claimant.id ~= cid then o.claimant = copy(claimant) end
	o.claimant.id = cid
	o.claimExpiresAt = nil
	if requestId ~= nil then
		o.requests[requestId] = true
	end
	history(o, now, "settling a" .. a.n, cid)
	self:event(L, "settle_started", o, { claimantId = cid, units = need, attempt = a.n })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", "nothing was taken: " .. tostring(err))
	end
	return self:drive(L, o)
end

function SupplyContractsCore:drive(L, o)
	self.busy[o.orderId] = true
	local ok, r = pcall(function() return self:driveBody(L, o) end)
	self.busy[o.orderId] = nil
	if not ok then
		error(r, 0) -- the saved intent stays; reconcile finishes it later
	end
	return r
end

-- Finishes a settling attempt. Same boot: the native result decides. Later boot: [A-3] table.
function SupplyContractsCore:driveBody(L, o)
	local a = o.attempts[#o.attempts]
	local cid = a.claimantId
	local boot = self:currentBoot(L)
	if a.v ~= o.terms.v or a.tag ~= o.terms.tag then
		return self:toReview(L, o, "TERMS_CHANGED", { attempt = a.n })
	end
	if not self.goods.exists(cid) then
		return self:toReview(L, o, "CLAIMANT_GONE", { claimant = cid })
	end
	local prior = self.wallet.payee(self:payKey(L, o))
	if prior and prior ~= cid then
		return self:toReview(L, o, "WORLD_AHEAD", { previousPayee = prior })
	end
	if a.boot == boot then
		if not self.goods.online(cid) then return waitResult() end
		local code, states = self:nativePlan(L, o, a, false)
		return self:applyOutcome(L, o, a, code, states)
	end
	-- a later boot: the outcome of this attempt was never saved
	-- The world save may predate several attempts. Never combine a replayed
	-- remainder with ledger-only units from an earlier, rolled-back delivery.
	for i = 1, #o.attempts - 1 do
		local earlier = o.attempts[i]
		if attemptUnits(earlier) > 0 then
			local evidence = self:attemptEvidence(L, o, earlier)
			if evidence ~= "all" then
				return self:toReview(L, o, "INCONSISTENT", { attempt = i, proofs = evidence })
			end
		end
	end
	local expected = marker(o, o.orderId .. "-r1", o.payout - feeFor(o, o.payout, false))
	local m = self.wallet.proof(cid, self:payKey(L, o))
	local present, absent, mismatch = self:readProofs(L, o, { a })
	if m == expected then
		if absent == 0 and mismatch == 0 then
			return self:finalize(L, o, a, "already")                    -- E1
		end
		return self:toReview(L, o, "INCONSISTENT", { marker = m, present = present, absent = absent })  -- E2
	end
	if m ~= nil then
		return self:toReview(L, o, "FOREIGN_MARKER", { marker = m })   -- E3
	end
	local att = self:attest(L, cid)
	if att == "lost" then
		return self:toReview(L, o, "STORE_LOST", { attest = att })
	end
	if mismatch > 0 or (present > 0 and att ~= "ok") then
		return self:toReview(L, o, "INCONSISTENT", { attest = att, present = present, mismatch = mismatch })
	end
	if not self.goods.online(cid) then return waitResult() end
	local code, states = self:nativePlan(L, o, a, true)
	if code ~= "ok" then return waitResult() end
	local allProof, allNot, someProof = true, true, false
	for i, p in ipairs(a.plan) do
		local s = states[i]
		if s == "proof" then
			someProof, allNot = true, false
		else
			allProof = false
			if not notTaken(s, p, att) then allNot = false end
		end
	end
	if allProof then
		return self:finalize(L, o, a, nil)                              -- E4: pay now
	end
	local restNot = true
	for i, p in ipairs(a.plan) do
		if states[i] ~= "proof" and not notTaken(states[i], p, att) then restNot = false end
	end
	if allNot or restNot then
		-- E5 / E8: run (the rest of) the plan and pay in this task
		code, states = self:nativePlan(L, o, a, false)
		return self:applyOutcome(L, o, a, code, states)
	end
	local evidence = { attest = att, states = states }
	if self.config.snapshotsTaskAtomic and att == "ok" then
		-- E7 / E9 with V0 proven: no proof means not taken
		local rec = {}
		for i in ipairs(a.plan) do rec[i] = states[i] == "proof" and "proof" or "refused" end
		return self:applyOutcome(L, o, a, someProof and "partial" or "refused", rec)
	end
	if att == "unproven" then
		return self:toReview(L, o, "UNPROVEN_PARTIAL", evidence)
	end
	return self:toReview(L, o, someProof and "PARTIAL_STUCK" or "UNPROVEN_ABSENT", evidence)
end

-- A native result in this boot: record it with the transition in one save (never a reset that forgets proofs).
function SupplyContractsCore:applyOutcome(L, o, a, code, states)
	if code == "transient" or code == "ok" then
		o.lastWait = self.clock.now()
		return waitResult("delivery waits: the supplier is offline or trading")
	end
	local now = self.clock.now()
	local rec = {}
	for i in ipairs(a.plan) do
		local s = states[i]
		rec[i] = (s == "done" or s == "proof") and s or ((s == "refused") and "refused" or "notrun")
	end
	if code == "done" then
		for i in ipairs(a.plan) do
			if not COUNTED[rec[i]] then error("native reported done with a step not taken", 0) end
		end
	end
	a.steps = rec
	a.outcomeBoot = self:currentBoot(L)
	if code == "done" then
		return self:finalize(L, o, a, nil)
	end
	a.outcome = (code == "partial" or attemptUnits({ outcome = "partial", plan = a.plan, steps = rec }) > 0)
		and "partial" or "refused"
	o.takenUnits = countedUnits(o)
	if o.takenUnits > 0 then
		o.status = "held"                                                -- [A-4]
		history(o, now, "held", a.claimantId)
		self:event(L, "held", o, { claimantId = a.claimantId, takenUnits = o.takenUnits, attempt = a.n })
	else
		o.status = "claimed"
		o.claimExpiresAt = now + (self.config.claimMinutes or 30) * 60
		history(o, now, "rolled_back", a.claimantId)
		self:event(L, "rolled_back", o, { claimantId = a.claimantId, attempt = a.n })
	end
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return result(false, o.status == "held" and "held" or "insufficient_stock",
		"the goods changed during delivery; " .. o.takenUnits .. " of " .. o.quantity ..
		" are kept on the order, nothing was paid yet", { takenUnits = o.takenUnits })
end

-- All units are taken (attempt a done): pay through the marker in this task and write the receipt.
-- payState "already" when the marker shows the payment landed before a crash.
function SupplyContractsCore:finalize(L, o, a, payState)
	local now = self.clock.now()
	local cid = a.claimantId
	if a.outcome == nil then
		a.outcome = "done"
		a.outcomeBoot = self:currentBoot(L)
		if a.steps == nil then
			a.steps = {}
			for i in ipairs(a.plan) do a.steps[i] = "proof" end
		end
	end
	o.takenUnits = countedUnits(o)
	assert(o.takenUnits == o.quantity, "finalize with missing units")
	local g = gross(o, o.quantity)
	local fee = feeFor(o, g, false)
	local net = g - fee
	local receiptId = o.orderId .. "-r1"
	local state = payState
	if state == nil then
		state = self:payNow(L, o, cid, receiptId, net)
	end
	if state == "foreign" then
		o.status = "settling"
		return self:toReview(L, o, "FOREIGN_MARKER", { receiptId = receiptId })
	end
	o.escrow.remaining = 0
	o.escrow.fee = fee
	if state == "owed" then
		o.escrow.owed = net
	else
		o.escrow.paid = net
	end
	if fee > 0 then
		local feeAccount = self.config.feeAccount or "fees"
		L.accounts[feeAccount] = (L.accounts[feeAccount] or 0) + fee
	end
	local goods = {}
	local used = {}
	for _, x in ipairs(o.attempts) do
		if attemptUnits(x) > 0 then
			table.insert(used, x.n)
			for i, p in ipairs(x.plan) do
				if COUNTED[x.steps[i]] then table.insert(goods, copy(p)) end
			end
		end
	end
	local ev = self:event(L, "settled", o, { receiptId = receiptId, claimantId = cid, claimantKind = a.claimantKind,
		net = net, fee = fee, units = o.quantity, payoutState = state == "owed" and "owed" or "paid" })
	o.receipt = {
		receiptId = receiptId, orderId = o.orderId, claimantId = cid, claimantName = a.claimantName,
		claimantKind = a.claimantKind, units = o.quantity, template = o.goods.template, gross = g, fee = fee, net = net,
		payoutState = state == "owed" and "owed" or "paid", settledAt = now, boot = self:currentBoot(L),
		seq = ev.seq, attempts = used, goods = goods, saleKey = "supply:" .. o.orderId,
	}
	L.income["supply:" .. o.orderId] = L.income["supply:" .. o.orderId] or
		{ source = "contract_delivery", amount = net, ref = receiptId, at = now }
	o.status = "settled"
	o.claimExpiresAt = nil
	o.lastWait = nil
	history(o, now, "settled", cid)
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	local payment = state == "owed" and ", owed " or ", paid "
	return result(true, "settled", "delivered " .. o.quantity .. " " .. (o.goods.label or "items") .. payment .. net,
		{ receipt = copy(o.receipt) })
end

-- One compare-and-pay on the wallet record: "paid" | "already" | "owed" (bank full or offline) | "foreign".
function SupplyContractsCore:payNow(L, o, cid, receiptId, net)
	local key = self:payKey(L, o)
	local prior = self.wallet.payee(key)
	if prior and prior ~= cid then return "foreign" end
	local want = marker(o, receiptId, net)
	local m = self.wallet.proof(cid, key)
	if m == want then return "already" end
	if m ~= nil then return "foreign" end
	if net <= 0 then return "paid" end
	if self.goods.online(cid) and self.wallet.canReceive(cid, net) and
		self.wallet.pay(cid, key, want, net, self:stampKey(L), L.ledgerId) then
		return "paid"
	end
	return "owed"
end

-- One attempt's counted steps (all steps while it runs) against the proof store: "all" | "none" | "mixed" |
-- "mismatch". One native call is one task, so a finished attempt's proofs are all present or all absent unless it
-- was continued across a boot.
function SupplyContractsCore:attemptEvidence(L, o, a)
	local present, absent, mismatch = 0, 0, 0
	for i, p in ipairs(a.plan) do
		if a.outcome == nil or COUNTED[a.steps[i]] then
			local v = self.wallet.proof(a.claimantId, self:proofKey(L, o, a, p))
			if v == nil then
				absent = absent + 1
			elseif v == p.before .. "/" .. p.after then
				present = present + 1
			else
				mismatch = mismatch + 1
			end
		end
	end
	if mismatch > 0 then return "mismatch" end
	if absent == 0 then return "all" end
	if present == 0 then return "none" end
	return "mixed"
end

-- Counted steps of these attempts carry no proof: are all of them back at `before` and provably not taken
-- ([A-3])? Returns "yes" | "no" | "wait", plus the evidence.
function SupplyContractsCore:allNotTaken(L, o, attempts, att)
	for _, a in ipairs(attempts) do
		local which = {}
		for i in ipairs(a.plan) do if COUNTED[a.steps[i]] then which[i] = true end end
		local code, states = self:nativePlan(L, o, a, true, which)
		if code ~= "ok" then return "wait" end
		for i, p in ipairs(a.plan) do
			if which[i] and not notTaken(states[i], p, att) then
				return "no", { attempt = a.n, states = states, attest = att }
			end
		end
	end
	return "yes"
end

local function countedSteps(a)
	local which = {}
	for i in ipairs(a.plan) do if COUNTED[a.steps[i]] then which[i] = true end end
	return which
end

-- Held attempts from an earlier boot are recounted from proofs before they are used again ([A-4]).
-- Returns nil when the order may go on, else a result (wait or review).
function SupplyContractsCore:checkHeld(L, o)
	local boot = self:currentBoot(L)
	local stale = {}
	for _, a in ipairs(o.attempts) do
		if attemptUnits(a) > 0 and a.outcomeBoot < boot and a.confirmedBoot ~= boot then
			table.insert(stale, a)
		end
	end
	if #stale == 0 then return nil end
	local cid = stale[1].claimantId
	if not self.goods.exists(cid) then
		return self:toReview(L, o, "CLAIMANT_GONE", { claimant = cid })
	end
	local att = self:attest(L, cid)
	if att == "lost" then
		return self:toReview(L, o, "STORE_LOST", { attest = att })
	end
	local missing = {}
	for _, a in ipairs(stale) do
		local ev = self:attemptEvidence(L, o, a)
		if a.confirmedBoot and ev ~= "all" then
			-- A matched restart already saw these units. Missing evidence now
			-- means the world has changed under the ledger, not an untaken plan.
			return self:toReview(L, o, "INCONSISTENT", { attempt = a.n, proofs = ev, confirmed = a.confirmedBoot })
		end
		if ev == "mismatch" or ev == "mixed" or (ev == "all" and att ~= "ok") then
			return self:toReview(L, o, "INCONSISTENT", { attest = att, attempt = a.n, proofs = ev })
		end
		if ev == "all" then
			a.confirmedBoot = boot
			self.dirty = true
		else
			table.insert(missing, a)
		end
	end
	if #missing == 0 then return nil end
	if not self.goods.online(cid) then return waitResult() end
	local verdict, evidence = self:allNotTaken(L, o, missing, att)
	if verdict == "wait" then return waitResult() end
	if verdict == "no" then
		return self:toReview(L, o, att == "unproven" and "UNPROVEN_PARTIAL" or "ROLLED_BACK", evidence)
	end
	-- those attempts never happened in this world (a crash rolled it back): they count nothing
	local now = self.clock.now()
	for _, a in ipairs(missing) do
		a.outcome = "void"
		self:event(L, "attempt_void", o, { attempt = a.n })
	end
	o.takenUnits = countedUnits(o)
	if o.takenUnits == 0 then
		o.status = "claimed"
		o.claimExpiresAt = now + (self.config.claimMinutes or 30) * 60
	end
	history(o, now, "attempts void after a world rollback", "worker")
	self.dirty = true
	return nil
end

-- Receipts after an earlier boot or a later-boot payment, and owed receipts ([A-6], [A-7]).
function SupplyContractsCore:settleReceipt(L, o)
	local rc = o.receipt
	local cid = rc.claimantId
	local boot = self:currentBoot(L)
	local now = self.clock.now()
	local want = marker(o, rc.receiptId, rc.net)
	local prior = self.wallet.payee(self:payKey(L, o))
	if prior and prior ~= cid then
		return self:toReview(L, o, "FOREIGN_MARKER", { previousPayee = prior })
	end
	local m = self.wallet.proof(cid, self:payKey(L, o))
	local crossBoot = (rc.paidBoot or rc.boot) ~= boot
	if o.confirmedBoot and crossBoot then
		-- Never replay a previously confirmed payment. A later rollback can
		-- remove a wallet marker while leaving the claimant's stamp intact.
		local last = o.reviewHistory and o.reviewHistory[#o.reviewHistory]
		local accepted = last and last.decision and last.decision.applied and last.decision.kind == "confirm-paid"
		if m ~= want and (m ~= nil or (not accepted and self.goods.exists(cid))) then
			return self:toReview(L, o, "INCONSISTENT", { receipt = rc.receiptId, confirmed = o.confirmedBoot })
		end
		o.confirmedBoot = boot
		self.dirty = true
		return nil
	end
	if m == want then
		if rc.payoutState == "owed" then
			o.escrow.owed, o.escrow.paid = 0, rc.net
			rc.payoutState = "paid"
			rc.paidBoot = boot
			self:event(L, "owed_paid", o, { claimantId = cid, amount = rc.net, receiptId = rc.receiptId })
		elseif crossBoot then
			o.confirmedBoot = boot
			self:attest(L, cid)
			self:event(L, "confirmed", o, { receiptId = rc.receiptId })
		end
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return result(true, "confirmed", "delivery confirmed")
	end
	if m ~= nil then
		return self:toReview(L, o, "FOREIGN_MARKER", { marker = m })
	end
	if not self.goods.exists(cid) then
		if rc.payoutState == "owed" then
			return self:toReview(L, o, "CLAIMANT_GONE", { claimant = cid })
		end
		o.confirmedBoot = boot
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return result(true, "confirmed", "claimant gone, receipt kept")
	end
	local rerun = {}
	if crossBoot or rc.payoutState == "paid" then
		local att = self:attest(L, cid)
		if att == "lost" then
			return self:toReview(L, o, "STORE_LOST", { attest = att })
		end
		for _, a in ipairs(o.attempts) do
			if attemptUnits(a) > 0 then
				local ev = self:attemptEvidence(L, o, a)
				if ev == "mismatch" or ev == "mixed" or (ev == "all" and att ~= "ok") then
					return self:toReview(L, o, "INCONSISTENT", { attest = att, attempt = a.n, proofs = ev })
				end
				if ev == "none" then table.insert(rerun, a) end
			end
		end
		if #rerun > 0 then
			-- a crash took those debits out of the world (E5), or the store was lost
			if not self.goods.online(cid) then return waitResult() end
			local verdict, evidence = self:allNotTaken(L, o, rerun, att)
			if verdict == "wait" then return waitResult() end
			if verdict == "no" then
				return self:toReview(L, o, att == "unproven" and "UNPROVEN_PARTIAL" or "ROLLED_BACK", evidence)
			end
		end
	end
	if not self.goods.online(cid) or not self.wallet.canReceive(cid, rc.net) then
		if self.dirty then self.dirty = nil; self:save(L) end
		return waitResult("payout waits until the supplier is online with room in the bank")
	end
	-- run the lost steps again and pay, in this task (E5 replay); then pay through the marker
	for _, a in ipairs(rerun) do
		local which = countedSteps(a)
		local code, states = self:nativePlan(L, o, a, false, which)
		for i in pairs(which) do
			if code ~= "done" or not COUNTED[states[i]] then
				return self:toReview(L, o, "ROLLED_BACK", { replay = true, attempt = a.n, code = code })
			end
		end
	end
	if #rerun > 0 then
		self:event(L, "replay", o, { receiptId = rc.receiptId })
	end
	local state = self:payNow(L, o, cid, rc.receiptId, rc.net)
	if state == "foreign" then
		return self:toReview(L, o, "FOREIGN_MARKER", {})
	end
	if state == "owed" then
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return waitResult("payout waits until the supplier is online with room in the bank")
	end
	if rc.payoutState == "owed" then
		o.escrow.owed, o.escrow.paid = 0, rc.net
		rc.payoutState = "paid"
		self:event(L, "owed_paid", o, { claimantId = cid, amount = rc.net, receiptId = rc.receiptId })
	end
	-- a payment made in this boot is confirmed only after a later boot reads its marker
	rc.paidBoot = boot
	o.confirmedBoot = nil
	history(o, now, "paid " .. rc.receiptId, "worker")
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return result(true, "paid", "payout " .. rc.net .. " paid", { receipt = copy(rc) })
end

-- Recovery -----------------------------------------------------------------------------------------------------

-- Every worker tick: finishes settling attempts, held closes, owed payouts, receipts from earlier boots, and held
-- attempts that need a recount; carries out saved review decisions. Cheap when nothing is due.
function SupplyContractsCore:reconcile(onlyClaimant)
	local L = self:load()
	local boot = self:currentBoot(L)
	local out = {}
	local ids = {}
	for id in pairs(L.orders) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local o = L.orders[id]
		local who = (o.claimant and o.claimant.id) or (o.receipt and o.receipt.claimantId)
		if onlyClaimant == nil or who == onlyClaimant then
			local r
			if o.status == "review" then
				if o.review.decision and not o.review.decision.applied then
					r = self:applyDecision(L, o)
				end
			elseif o.status == "settling" and not self.busy[id] then
				r = self:drive(L, o)
			elseif o.status == "held" and o.closing then
				r = self:finishClose(L, o)
			elseif o.status == "held" and self.goods.online(o.claimant.id) then
				r = self:checkHeld(L, o)
				if self.dirty then
					self.dirty = nil
					local ok, err = self:save(L)
					r = result(ok, ok and "rechecked" or "store_error", err)
				end
			elseif o.receipt and (o.receipt.payoutState == "owed" or
				(o.confirmedBoot ~= boot and (o.receipt.paidBoot or o.receipt.boot) ~= boot)) then
				r = self:settleReceipt(L, o)
			end
			if r ~= nil and r.code ~= "pending" then table.insert(out, r) end
		end
		if self.storageError then break end
	end
	if self.dirty then
		self.dirty = nil
		self:save(L)
	end
	return out
end

-- The board's "collect" request: pay this claimant's owed receipts now if possible.
function SupplyContractsCore:collectOwed(claimantId)
	local cid = tostring(claimantId)
	local before = self:owedFor(cid)
	if before == 0 then
		return result(true, "nothing_owed", "nothing owed", { paid = 0 })
	end
	if not self.goods.online(cid) then
		return result(false, "offline", "claimant is not online")
	end
	self:reconcile(cid)
	local after = self:owedFor(cid)
	if after > 0 then
		return result(false, "wallet_full", "some payouts still wait for room in your bank", { paid = before - after })
	end
	return result(true, "ok", "paid " .. before, { paid = before })
end

function SupplyContractsCore:owedFor(cid)
	local L = self:load()
	local n = 0
	for _, o in pairs(L.orders) do
		local rc = o.receipt
		if rc and rc.claimantId == tostring(cid) and rc.payoutState == "owed" then n = n + rc.net end
	end
	return n
end

-- Cancel, expiry, pro-rata close ([A-5]) -------------------------------------------------------------------------

function SupplyContractsCore:refundRemaining(L, o)
	local r = o.escrow.remaining
	if r > 0 then
		L.accounts[o.escrow.account] = (L.accounts[o.escrow.account] or 0) + r
		o.escrow.refunded = o.escrow.refunded + r
		o.escrow.remaining = 0
	end
end

function SupplyContractsCore:closeOrder(L, o, why, by)
	local now = self.clock.now()
	if o.status == "held" then
		o.closing = { reason = why, by = by, at = now }
		history(o, now, "closing " .. why, by)
		self:event(L, "closing", o, { reason = why })
		assert(self:save(L))
		self:finishClose(L, o)
		return
	end
	-- open or claimed: nothing taken
	self:refundRemaining(L, o)
	o.status = why
	o.claimExpiresAt = nil
	history(o, now, why, by)
	self:event(L, why, o, { by = by, refunded = o.escrow.refunded })
end

-- A held order with a saved close intent: recount the held units, issue -p1 (owed), refund the rest.
function SupplyContractsCore:finishClose(L, o)
	local c = o.closing
	local r = self:checkHeld(L, o)
	if r ~= nil then
		return r -- waits for the claimant, or went to review (closing kept for the decision)
	end
	local now = self.clock.now()
	if o.takenUnits == 0 then
		self:refundRemaining(L, o)
		o.status, o.closing = c.reason, nil
		history(o, now, c.reason, c.by)
		self:event(L, c.reason, o, { by = c.by, refunded = o.escrow.refunded })
	else
		local units = o.takenUnits
		local g = gross(o, units)
		local receiptId = o.orderId .. "-p1"
		local ev = self:event(L, c.reason, o, { by = c.by, receiptId = receiptId, units = units, net = g })
		local goods, used, cid = {}, {}, nil
		for _, a in ipairs(o.attempts) do
			if attemptUnits(a) > 0 then
				table.insert(used, a.n)
				cid = a.claimantId
				for i, p in ipairs(a.plan) do
					if COUNTED[a.steps[i]] then table.insert(goods, copy(p)) end
				end
			end
		end
		o.receipt = {
			receiptId = receiptId, orderId = o.orderId, claimantId = cid, claimantName = o.claimant.name,
			claimantKind = o.claimant.kind or "player", units = units, template = o.goods.template, gross = g,
			fee = 0, net = g, payoutState = "owed", settledAt = now, partial = true, closedBy = c.reason,
			boot = self:currentBoot(L), seq = ev.seq, attempts = used, goods = goods,
		}
		o.escrow.owed = g
		o.escrow.remaining = o.escrow.remaining - g
		self:refundRemaining(L, o)
		o.status, o.closing = c.reason, nil
		history(o, now, c.reason .. " pro rata " .. units .. "/" .. o.quantity, c.by)
	end
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return result(true, o.status, "closed: " .. o.status)
end

-- Returns true if it changed the order (caller saves).
function SupplyContractsCore:expireOne(L, o, now)
	if o.closing then
		return false -- reconcile finishes it
	end
	local lapsed = false
	if o.status == "claimed" and (o.claimExpiresAt or 0) <= now then
		lapsed = true
		o.status = "open"
		o.claimant = nil
		o.claimExpiresAt = nil
		self:event(L, "claim_lapsed", o)
	end
	if (o.status == "open" or o.status == "claimed" or o.status == "held") and now > SupplyContractsCore.dueAt(o) then
		self:closeOrder(L, o, "expired", "deadline")
		return true
	end
	return lapsed
end

function SupplyContractsCore:expireAll()
	local L = self:load()
	local now, changed = self.clock.now(), false
	for _, o in pairs(L.orders) do
		if self:expireOne(L, o, now) then
			changed = true
		end
	end
	if changed then
		assert(self:save(L))
	end
	return changed
end

function SupplyContractsCore:cancel(orderId, by)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	if self.busy[orderId] or o.status == "settling" or o.status == "review" or o.closing then
		return result(false, "in_progress", "a delivery is being settled or checked; try again")
	end
	if FINISHED[o.status] then
		return result(false, "already_" .. o.status, "order is already " .. o.status)
	end
	self:closeOrder(L, o, "cancelled", by)
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", o.status == "held" and "closing" or "cancelled", { receipt = copy(o.receipt) })
end

-- Owner decisions (§6.4, [A-11]) --------------------------------------------------------------------------------

-- Saves the decision record first; the effect follows in this task or (after a crash) on the next reconcile.
function SupplyContractsCore:resolve(orderId, kind, note, by, flags)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then return result(false, "not_found", "no such order") end
	if o.status ~= "review" then return result(false, "not_in_review", "order is not held for review") end
	if not REVIEW_DECISIONS[kind] then return result(false, "bad_decision", "unknown decision " .. tostring(kind)) end
	if o.review.decision then return result(false, "already_decided", "a decision is already recorded") end
	local allowed = false
	for _, k in ipairs(o.review.proposed or {}) do if k == kind then allowed = true end end
	if not allowed then
		return result(false, "not_allowed", kind .. " is not allowed for " .. o.review.reason ..
			" (allowed: " .. table.concat(o.review.proposed or {}, ", ") .. ")")
	end
	o.review.decision = { kind = kind, by = by, at = self.clock.now(), note = note, flags = copy(flags or {}) }
	self:event(L, "decision", o, { kind = kind, by = by })
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	return self:applyDecision(L, o)
end

-- Units a decision rests on: recorded counted steps of finished attempts (same-boot native results, or accepted
-- earlier) plus the proven steps of the unfinished attempt.
function SupplyContractsCore:decisionUnits(L, o)
	local units, live = 0, {}
	for _, a in ipairs(o.attempts) do
		if a.outcome == nil then
			for i, p in ipairs(a.plan) do
				if self.wallet.proof(a.claimantId, self:proofKey(L, o, a, p)) == p.before .. "/" .. p.after then
					units = units + p.take
					live[i] = true
				end
			end
		else
			units = units + attemptUnits(a)
		end
	end
	return units, live
end

function SupplyContractsCore:applyDecision(L, o)
	local d = o.review.decision
	local kind, flags = d.kind, d.flags or {}
	local now = self.clock.now()
	local boot = self:currentBoot(L)
	local reviewRec = o.review
	local running = o.attempts[#o.attempts]
	if running and running.outcome ~= nil then running = nil end
	local cid = (o.claimant and o.claimant.id) or (o.receipt and o.receipt.claimantId) or
		(o.attempts[#o.attempts] and o.attempts[#o.attempts].claimantId)
	local units, live = self:decisionUnits(L, o)

	local function settleBookkeeping()
		for _, a in ipairs(o.attempts) do
			if a.outcome ~= nil and a.outcome ~= "void" then a.confirmedBoot = boot end
		end
		reviewRec.decision.applied = true
		o.reviewHistory = o.reviewHistory or {}
		table.insert(o.reviewHistory, reviewRec)
		o.review = nil
		-- the owner accepted this claimant's store state: re-establish the stamp with the next effect ([A-2])
		if reviewRec.reason == "STORE_LOST" and cid and not self:frozen(L, cid) then
			L.claimants[cid] = { boot = boot }
		end
	end
	local function done(status, what)
		o.status = status
		settleBookkeeping()
		history(o, now, what, d.by)
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return result(true, "resolved", what)
	end
	local function closeRunning(all)
		if running then
			running.steps = {}
			for i in ipairs(running.plan) do running.steps[i] = (all or live[i]) and "proof" or "refused" end
			running.outcome = "partial"
			running.outcomeBoot = boot
		end
		o.takenUnits = countedUnits(o)
	end
	local function voidAll()
		for _, a in ipairs(o.attempts) do
			if a.steps == nil then
				a.steps = {}
				for i in ipairs(a.plan) do a.steps[i] = "refused" end
				a.outcomeBoot = boot
			end
			a.outcome = "void"
		end
		o.takenUnits = 0
	end
	local function refuse(msg)
		reviewRec.decision = nil
		self:save(L)
		return result(false, "not_allowed", msg)
	end

	if kind == "reopen" then
		if o.receipt then return refuse("a receipt exists; use confirm-paid or pay") end
		if units > 0 then return refuse("units are proven; reopen needs none") end
		voidAll()
		o.claimant, o.claimExpiresAt, o.closing = nil, nil, nil
		return done("open", "review reopened")
	elseif kind == "close-refund" then
		if o.receipt then return refuse("a receipt exists; use confirm-paid or pay") end
		if units > 0 and not flags.goodsForfeit then
			return refuse("units are proven: pass --goods-forfeit to close without paying for them")
		end
		voidAll()
		o.forfeitUnits = units
		self:refundRemaining(L, o)
		o.closing = nil
		self:event(L, "cancelled", o, { by = d.by, refunded = o.escrow.refunded, forfeit = units })
		return done("cancelled", "review closed with refund")
	elseif kind == "hold" then
		if o.receipt or units == 0 or units >= o.quantity then return refuse("hold needs some, not all, units") end
		closeRunning(false)
		return done("held", "review: proven units held")
	elseif kind == "pay-partial" then
		if o.receipt or units == 0 or units >= o.quantity then
			return refuse("pay-partial needs some, not all, units")
		end
		closeRunning(false)
		o.closing = o.closing or { reason = "cancelled", by = d.by, at = now }
		o.status = "held"
		settleBookkeeping()
		return self:finishClose(L, o)
	elseif kind == "confirm-paid" or kind == "pay" then
		if o.receipt then
			local rc = o.receipt
			if kind == "pay" then
				if not self.goods.online(rc.claimantId) then
					return waitResult("decision saved; payment waits until the supplier is online")
				end
				local state = self:payNow(L, o, rc.claimantId, rc.receiptId, rc.net)
				if state == "owed" then return waitResult("decision saved; payment waits for room in the bank") end
				if state == "foreign" then return refuse("another payment marker is present") end
				rc.paidBoot = boot
			elseif rc.payoutState == "owed" and not flags.force then
				return refuse("the receipt is owed: use pay, or pass --force after checking the bank")
			end
			if rc.payoutState == "owed" then
				o.escrow.owed, o.escrow.paid = 0, rc.net
				rc.payoutState = "paid"
			end
			o.confirmedBoot = kind == "confirm-paid" and boot or nil
			rc.resolvedBy = d.by
			return done(rc.partial and rc.closedBy or "settled", "review: receipt " .. kind)
		end
		if not running then return refuse("no unfinished delivery to settle; use hold or pay-partial") end
		if kind == "confirm-paid" then
			local want = marker(o, o.orderId .. "-r1", o.payout - feeFor(o, o.payout, false))
			if self.wallet.proof(running.claimantId, self:payKey(L, o)) ~= want and not flags.force then
				return refuse("the payment marker is absent: check the bank, then pass --force")
			end
		else
			if units < o.quantity and not flags.acceptMissing then
				return refuse("not every unit is proven: pass --accept-missing")
			end
			if not self.goods.online(running.claimantId) then
				return waitResult("decision saved; payment waits until the supplier is online")
			end
		end
		o.status = "settling"
		settleBookkeeping()
		local r = self:finalize(L, o, running, kind == "confirm-paid" and "already" or nil)
		if o.receipt then
			o.receipt.resolvedBy = d.by
			self:save(L)
		end
		return r
	end
	return refuse("unknown decision")
end

-- Read side (board, bots, reputation, news, journal) ---------------------------------------------------------

function SupplyContractsCore.view(o, now)
	return {
		orderId = o.orderId,
		templateKey = o.templateKey,
		status = o.status,
		issuer = copy(o.issuer),
		destination = copy(o.destination),
		contact = copy(o.contact),
		goods = copy(o.goods),
		quantity = o.quantity,
		takenUnits = o.takenUnits,
		missing = o.quantity - o.takenUnits,
		qualify = copy(o.qualify),
		payout = o.payout,
		feeRate = o.feeRate,
		terms = copy(o.terms),
		deadline = SupplyContractsCore.dueAt(o),
		termsDeadline = o.deadline,
		pausedSeconds = o.pausedSeconds or 0,
		secondsLeft = now and math.max(0, SupplyContractsCore.dueAt(o) - now) or nil,
		claimant = o.claimant and { id = o.claimant.id, name = o.claimant.name, kind = o.claimant.kind } or nil,
		claimExpiresAt = o.claimExpiresAt,
		closing = o.closing and o.closing.reason or nil,
		review = o.review and { reason = o.review.reason, proposed = copy(o.review.proposed),
			decision = o.review.decision and o.review.decision.kind } or nil,
		receipt = copy(o.receipt),
		nextJob = copy(o.nextJob),
	}
end

function SupplyContractsCore:getOrder(orderId)
	local L = self:load()
	local o = L.orders[orderId]
	return o and SupplyContractsCore.view(o, self.clock.now()) or nil
end

function SupplyContractsCore:listOrders(filter)
	local L = self:load()
	local now = self.clock.now()
	local out = {}
	for _, o in pairs(L.orders) do
		if filter == nil or filter(o) then
			table.insert(out, SupplyContractsCore.view(o, now))
		end
	end
	table.sort(out, function(a, b) return a.orderId < b.orderId end)
	return out
end

function SupplyContractsCore:eventsSince(seq)
	local L = self:load()
	local out = {}
	for _, e in ipairs(L.events) do
		if e.seq > (seq or 0) then
			table.insert(out, copy(e))
		end
	end
	return out
end

-- Money audit: every order's escrow adds up, nothing negative. Returns ok, list of problems.
function SupplyContractsCore.audit(L)
	local problems = {}
	for id, o in pairs(L.orders) do
		local ok, err = pcall(validateOrder, o, L)
		if not ok then table.insert(problems, id .. ": " .. tostring(err)) end
	end
	return #problems == 0, problems
end

return SupplyContractsCore
