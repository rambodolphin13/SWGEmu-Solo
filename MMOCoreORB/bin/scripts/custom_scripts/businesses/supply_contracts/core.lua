-- Solo: supply contracts v1, settlement engine (G6 First Shared Contract).
-- Spec: docs/businesses/SUPPLY-CONTRACTS-V1.md. Tests: docs/businesses/tests/supply_contracts_test.lua.
--
-- Plain Lua 5.3, no Core3 calls. Everything that touches the game goes through three adapters, so the same code runs
-- in core3 (supply_contracts.lua binds them) and in the tests (doubles):
--
--   store   load() -> ledger table or nil          save(ledger) -> true | false, err    (atomic replace)
--   goods   online(claimantId) -> bool
--           items(claimantId) -> { {oid, template, count, conditionDamage}, ... }  (the claimant's own goods)
--           debit(cid, orderId, step, template, verifyOnly) -> true only for a proven transition
--   wallet  canReceive(claimantId, amount) -> bool
--           marker(claimantId, orderId) -> receiptId | nil
--           pay(claimantId, amount, orderId, receiptId) -> bool
--             pay MUST add the credits and write the marker in one call on the same persistent object (the
--             character), so a crash keeps both or loses both. The marker is how settlement stays single.
--   clock   now() -> epoch seconds
--
-- One rule holds the design together: only one worker changes the ledger (core3: the single tick chain in
-- supply_contracts.lua). Every operation is load -> change -> save. Game effects come after a saved intent and are
-- checked against what can be observed (object counts, the payment marker), so a crash at any point is repaired
-- by reconcile() on a later boot without paying or taking twice.

SupplyContractsCore = {} -- global: core3 includeFile drops return values
SupplyContractsCore.__index = SupplyContractsCore
SupplyContractsCore.SCHEMA = 2

local FINISHED = { settled = true, cancelled = true, expired = true }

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

local function concat(a, b)
	local t = {}
	for _, x in ipairs(a or {}) do
		table.insert(t, copy(x))
	end
	for _, x in ipairs(b or {}) do
		table.insert(t, copy(x))
	end
	return t
end

local function result(ok, code, message, extra)
	local r = extra or {}
	r.ok = ok
	r.code = code
	r.message = message
	return r
end

function SupplyContractsCore.emptyLedger()
	return {
		schema = SupplyContractsCore.SCHEMA,
		boot = 0,
		seq = 0,           -- last event number
		nextOrder = 1,
		accounts = {},     -- name -> credits (funding sources and fee sinks)
		orders = {},       -- orderId -> order
		owed = {},         -- claimantId (string) -> { {orderId, receiptId, amount}, ... } payouts waiting for room
		income = {},       -- saleKey -> {source, amount, ref, at}   (anti-double-income registry)
		events = {},       -- append-only, newest last; trimmed to maxEvents
	}
end

-- Construction -------------------------------------------------------------------------------------------------

-- deps: { store, goods, wallet, clock, config, log }
function SupplyContractsCore.new(deps)
	local self = setmetatable({}, SupplyContractsCore)
	self.store = deps.store
	self.goods = deps.goods
	self.wallet = deps.wallet
	self.clock = deps.clock or { now = os.time }
	self.config = deps.config or {}
	self.log = deps.log or function() end
	self.busy = {} -- orderId -> true while this worker is inside a settlement (re-entry guard)
	return self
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

local function validatePlan(o, plan, units, seen)
	assert(dense(plan) <= units, "oversize plan")
	local total = 0
	for _, p in ipairs(plan) do
		assert(math.type(p.oid) == "integer" and p.oid > 0 and not seen[p.oid], "invalid or duplicated item")
		seen[p.oid] = true
		assert(natural(p.before) and natural(p.after) and natural(p.take, units) and p.take > 0 and
			p.before - p.after == p.take and natural(p.damage or 0, o.qualify.maxConditionDamage), "invalid debit")
		total = total + p.take
		assert(total <= units, "excess debit")
	end
	assert(total == units, "incomplete plan")
end

-- Recompute the only authorized payment from the funded order. Receipt,
-- settlement, history and escrow are independent copies of the authorization.
local function validateOrder(o, boot)
	local e, s, r, status = o.escrow, o.settlement, o.receipt, o.status
	local held, settling = status == "held", status == "settling"
	local closed = status == "cancelled" or status == "expired"
	assert(o.schema == SupplyContractsCore.SCHEMA and (held or settling or FINISHED[status] or
		status == "open" or status == "claimed"), "invalid order")
	assert(natural(o.payout) and o.payout > 0 and e.amount == o.payout and e.account == o.issuer.account and
		type(e.account) == "string" and type(o.feeRate) == "number" and o.feeRate >= 0 and o.feeRate <= 1 and
		natural(o.quantity) and o.quantity > 0 and natural(o.takenUnits, o.quantity) and
		type(o.goods.template) == "string" and o.goods.template == o.qualify.template and
		natural(o.qualify.maxConditionDamage or 0), "invalid terms")
	for _, k in ipairs({"remaining", "paid", "owed", "fee", "refunded"}) do
		assert(natural(e[k], e.amount), "invalid escrow " .. k)
	end
	assert(e.remaining + e.paid + e.owed + e.fee + e.refunded == e.amount, "escrow mismatch")
	assert((s ~= nil) == settling and (r ~= nil) == (status == "settled" or (closed and o.takenUnits > 0)),
		"unexpected receipt or intent")
	if o.pendingClose then
		assert(held and (o.pendingClose.reason == "expired" or o.pendingClose.reason == "cancelled"), "invalid close")
	end
	local seen = {}
	if not r then
		assert((held or settling or o.takenUnits == 0) and (not held or o.takenUnits > 0) and
			o.takenUnits < o.quantity and e.remaining == (closed and 0 or e.amount) and
			e.refunded == (closed and e.amount or 0), "invalid remaining escrow")
		validatePlan(o, o.heldGoods or {}, o.takenUnits, seen)
		if not s then return end
	end
	local proof = s or r
	local partial = r and closed
	local gross = partial and (o.payout * o.takenUnits // o.quantity) or o.payout
	local fee = partial and 0 or math.floor(gross * o.feeRate)
	local claimant = o.claimant
	assert(claimant and type(claimant.id) == "string" and claimant.id:match("^[1-9]%d*$") and
		math.type(tonumber(claimant.id)) == "integer" and proof.claimantId == claimant.id and
		proof.claimantName == claimant.name and (proof.claimantKind or "player") == (claimant.kind or "player") and
		proof.receiptId == o.orderId .. (partial and "-p1" or "-r1") and
		natural(proof.boot, boot) and proof.gross == gross and proof.fee == fee and proof.net == gross - fee,
		"payment authorization mismatch")
	if s then
		validatePlan(o, s.plan, o.quantity - o.takenUnits, seen)
		return
	end
	assert(r.orderId == o.orderId and r.template == o.goods.template and r.units == o.takenUnits and
		((partial and r.partial == true and r.closedBy == status and r.units < o.quantity) or
		 (not partial and not r.partial and r.units == o.quantity)) and
		e.remaining == 0 and e.refunded == e.amount - gross and e.fee == fee and
		((r.payoutState == "owed" and e.owed == r.net and r.net > 0) or
		 (r.payoutState == "paid" and e.paid == r.net)), "receipt disagrees with escrow")
	validatePlan(o, r.goods, r.units, seen)
end

function SupplyContractsCore:load()
	assert(not self.storageError, self.storageError)
	local L = self.store.load()
	assert(L, "supply ledger missing: restore the matched backup or explicitly provision a new world")
	assert(L.schema == SupplyContractsCore.SCHEMA, "unsupported supply ledger schema")
	for _, k in ipairs({"boot", "seq", "nextOrder"}) do
		assert(math.type(L[k]) == "integer" and L[k] >= 0, "invalid " .. k)
	end
	for _, k in ipairs({"accounts", "orders", "events", "owed", "income"}) do
		assert(type(L[k]) == "table", "missing ledger " .. k)
	end
	local n = dense(L.events)
	assert(n <= L.seq and (n > 0 or L.seq == 0), "missing ledger events")
	for i, ev in ipairs(L.events) do
		assert(ev.seq == L.seq - n + i, "invalid event sequence")
		if ev.type == "settled" then
			-- Orders are never deleted, so every settled event still has its receipt: they must agree.
			local o = type(ev.orderId) == "string" and L.orders[ev.orderId]
			local r = type(o) == "table" and o.receipt
			assert(type(r) == "table" and r.receiptId == ev.receiptId and r.claimantId == ev.claimantId and
				r.net == ev.net and r.fee == ev.fee and r.units == ev.units, "settled event does not match its receipt")
		end
	end
	local count = 0
	for id, o in pairs(L.orders) do
		local num = tonumber(id:match("%-(%d+)$"))
		assert(num and num > 0 and num < L.nextOrder and o.orderId == id and
			id == string.format("%s-%05d", self.config.orderPrefix or "sc", num), "invalid order sequence")
		count = count + 1
	end
	assert(count + 1 == L.nextOrder, "missing ledger orders")
	for account, amount in pairs(L.accounts) do
		assert(type(account) == "string" and natural(amount), "invalid account")
	end
	local ok, errors = SupplyContractsCore.audit(L)
	assert(ok, table.concat(errors, ", "))
	return L
end

function SupplyContractsCore:save(L)
	local ok, err = self.store.save(L)
	if not ok then
		self.storageError = err or "ledger save failed"
		self.log("ledger save failed: " .. tostring(err))
	end
	return ok, err
end

function SupplyContractsCore:event(L, kind, o, data)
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

-- A new boot: settled orders from earlier boots get checked once (reconcile). Call once at server start.
function SupplyContractsCore:startBoot(seedAccounts)
	local L = self:load()
	if L.boot == 0 and seedAccounts then
		assert(L.seq == 0 and not next(L.accounts), "refusing to seed a nonempty ledger")
		for account, amount in pairs(seedAccounts) do
			assert(math.type(amount) == "integer" and amount > 0, "invalid seed")
			L.accounts[account] = amount
			self:event(L, "funded", nil, { account = account, amount = amount, note = "seed" })
		end
	end
	L.boot = (L.boot or 0) + 1
	self:event(L, "boot", nil, { boot = L.boot })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", "ledger save failed: " .. tostring(err))
	end
	self.bootId = L.boot
	return result(true, "ok", "boot " .. L.boot, { boot = L.boot })
end

-- Funding ------------------------------------------------------------------------------------------------------

-- Credits that enter the ledger from outside (v1: the city budget, set by config). Returns the new balance.
function SupplyContractsCore:fund(account, amount, note)
	if type(amount) ~= "number" or amount <= 0 or amount ~= math.floor(amount) then
		return result(false, "bad_amount", "amount must be a positive whole number")
	end
	local L = self:load()
	L.accounts[account] = (L.accounts[account] or 0) + amount
	self:event(L, "funded", nil, { account = account, amount = amount, note = note })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "funded", { balance = L.accounts[account] })
end

-- Orders -------------------------------------------------------------------------------------------------------

-- spec: { issuer = {kind, id, name, account}, destination = {...}, goods = {kind, template, label},
--         quantity, qualify = {template, maxConditionDamage}, payout, feeRate, durationHours, contact, nextJob }
function SupplyContractsCore:createOrder(spec, by)
	if type(spec) ~= "table" or type(spec.quantity) ~= "number" or spec.quantity < 1 or spec.quantity ~= math.floor(spec.quantity) then
		return result(false, "bad_order", "quantity must be a positive whole number")
	end
	if type(spec.payout) ~= "number" or spec.payout < 1 or spec.payout ~= math.floor(spec.payout) then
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
	L.nextOrder = L.nextOrder + 1
	L.accounts[account] = L.accounts[account] - spec.payout

	local o = {
		orderId = orderId,
		schema = SupplyContractsCore.SCHEMA,
		templateKey = spec.key,
		issuer = copy(spec.issuer),
		destination = copy(spec.destination),
		contact = copy(spec.contact),
		goods = copy(spec.goods),
		quantity = spec.quantity,
		qualify = copy(spec.qualify),
		payout = spec.payout,
		feeRate = spec.feeRate or 0,
		createdAt = now,
		deadline = now + math.floor((spec.durationHours or 72) * 3600),
		status = "open",
		takenUnits = 0,
		escrow = { account = account, amount = spec.payout, remaining = spec.payout, paid = 0, owed = 0, fee = 0, refunded = 0 },
		nextJob = copy(spec.nextJob),
		requests = {},
	}
	history(o, now, "created", by)
	L.orders[orderId] = o
	self:event(L, "order_created", o, { payout = o.payout, quantity = o.quantity })

	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "order " .. orderId .. " created", { orderId = orderId, order = copy(o) })
end

local function claimActive(o, now)
	return o.claimant ~= nil and (o.status == "held" or (o.claimExpiresAt or 0) > now)
end

-- Reserve an order for one claimant for claimMinutes. Optional: submit() claims implicitly.
-- claimant: { id, name, kind = "player" | "bot" }
function SupplyContractsCore:claim(orderId, claimant)
	local L = self:load()
	local o = L.orders[orderId]
	if o == nil then
		return result(false, "not_found", "no such order")
	end
	local now = self.clock.now()
	self:expireOne(L, o, now)
	local r = self:closedResult(o, claimant.id)
	if r ~= nil then
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return r
	end
	if o.status == "settling" then
		return result(false, "in_progress", "a delivery for this order is being settled")
	end
	if claimActive(o, now) and tostring(o.claimant.id) ~= tostring(claimant.id) then
		return result(false, "claimed_by_other", "claimed by " .. tostring(o.claimant.name))
	end
	if o.status ~= "held" then
		o.status = "claimed"
	end
	o.claimant = copy(claimant)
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

-- Returns a result for orders that can no longer take a delivery (nil if it still can).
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

-- Money --------------------------------------------------------------------------------------------------------

-- Pays (or records as owed) and returns "paid" | "owed" | "already" | "none". Single per receiptId via the marker.
function SupplyContractsCore:payClaimant(L, o, claimantId, amount, receiptId)
	if amount <= 0 then
		return "none"
	end
	if self.wallet.marker(claimantId, o.orderId) == receiptId then
		return "already"
	end
	local key = tostring(claimantId)
	for _, w in ipairs(L.owed[key] or {}) do
		if w.receiptId == receiptId then
			return "owed"
		end
	end
	if self.wallet.canReceive(claimantId, amount) and self.wallet.pay(claimantId, amount, o.orderId, receiptId) then
		return "paid"
	end
	L.owed[key] = L.owed[key] or {}
	table.insert(L.owed[key], { orderId = o.orderId, receiptId = receiptId, amount = amount })
	return "owed"
end

-- Pays what the ledger holds for this claimant as soon as the wallet has room.
function SupplyContractsCore:collectOwed(claimantId)
	local L = self:load()
	local key = tostring(claimantId)
	local list = L.owed[key]
	if list == nil or #list == 0 then
		return result(true, "nothing_owed", "nothing owed", { paid = 0 })
	end
	if not self.goods.online(claimantId) then
		return result(false, "offline", "claimant is not online")
	end
	local keep, paid = {}, 0
	for _, w in ipairs(list) do
		local o = L.orders[w.orderId]
		-- The owed row is itself the durable intent. A retry after pay but before save
		-- acknowledges the same receipt without adding another credit.
		local already = self.wallet.marker(claimantId, w.orderId) == w.receiptId
		local verified = self:applyPlan(o, o.receipt.goods, true) == o.receipt.units
		if verified and (already or (self.wallet.canReceive(claimantId, w.amount)
			and self.wallet.pay(claimantId, w.amount, w.orderId, w.receiptId))) then
			if not already then paid = paid + w.amount end
			self:moveOwedToPaid(o, w.amount)
			o.confirmedBoot = nil
			o.paymentBoot = L.boot
			self:event(L, "owed_paid", o, { claimantId = claimantId, amount = w.amount, receiptId = w.receiptId })
		else
			table.insert(keep, w)
		end
	end
	L.owed[key] = (#keep > 0) and keep or nil
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	if #keep > 0 then
		return result(false, "wallet_full", "some payouts still wait for room in your bank", { paid = paid })
	end
	return result(true, "ok", "paid " .. paid, { paid = paid })
end

function SupplyContractsCore:moveOwedToPaid(o, amount)
	if o ~= nil then
		o.escrow.owed = o.escrow.owed - amount
		o.escrow.paid = o.escrow.paid + amount
		if o.receipt ~= nil and o.receipt.payoutState == "owed" and o.escrow.owed == 0 then
			o.receipt.payoutState = "paid"
		end
	end
end

-- Anti-double-income: one income source per sale key, first claim wins. Settlement claims "supply:<orderId>".
-- The patron simulator and real employees must call this for any income they book from contract goods.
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

-- Splits the claimant's items into eligible and rejected (right template, failed the quality rule).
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
			if q.maxConditionDamage ~= nil and damage > q.maxConditionDamage then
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

-- A restored OID can be visible to another player before its original owner
-- logs in. Reserve it globally until the previous boot has been reconciled.
local function reserved(L)
	local ids = {}
	local function reserve(plan)
		for _, p in ipairs(plan or {}) do ids[tostring(p.oid)] = true end
	end
	for _, o in pairs(L.orders) do
		if o.settlement then reserve(o.settlement.plan) end
		if not o.receipt then reserve(o.heldGoods) end
		if o.receipt and not o.confirmedBoot and (o.receipt.boot ~= L.boot or o.receipt.shortfall) then
			reserve(o.receipt.goods)
		end
	end
	return ids
end

-- Settlement ---------------------------------------------------------------------------------------------------

-- The one settlement entry point. claimant: { id, name, kind }. requestId: caller's id for this attempt (a repeat
-- with the same requestId, or any repeat after payment, returns the same receipt and changes nothing).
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

	if o.status == "settling" then
		if tostring(o.settlement.claimantId) ~= tostring(claimant.id) then
			return result(false, "in_progress", "another supplier's delivery is being settled")
		end
		-- the same supplier again: finish what was started (crash or retry)
		return self:drive(L, o)
	end

	if claimActive(o, now) and tostring(o.claimant.id) ~= tostring(claimant.id) then
		return result(false, "claimed_by_other", "claimed by " .. tostring(o.claimant.name))
	end
	if not self.goods.online(claimant.id) then
		return result(false, "offline", "claimant is not online")
	end

	if requestId and o.requests[requestId] then
		return result(false, "already_processed", "goods changed. Review the remainder before submitting a new delivery")
	end
	local need = o.quantity - o.takenUnits
	local eligible, have, _, rejectedUnits = self:qualifyItems(o, self.goods.items(claimant.id), reserved(L))
	if have < need then
		if rejectedUnits > 0 then
			return result(false, "wrong_quality", string.format("%d of your %d %s do not meet the order (need %d good ones)",
				rejectedUnits, have + rejectedUnits, o.goods.label or "items", need), { have = have, need = need, rejected = rejectedUnits })
		end
		return result(false, "insufficient_stock", string.format("you have %d of %d %s", have, need, o.goods.label or "items"),
			{ have = have, need = need })
	end

	local gross = o.escrow.remaining
	local fee = math.floor(gross * (o.feeRate or 0))
	local net = gross - fee
	if not self.wallet.canReceive(claimant.id, net) then
		return result(false, "wallet_full", "your bank cannot take " .. net .. " more credits; nothing was taken")
	end

	-- write-ahead intent: from here every step can be checked and finished after a crash
	o.status = "settling"
	o.claimant = copy(claimant)
	o.settlement = {
		claimantId = claimant.id,
		claimantName = claimant.name,
		claimantKind = claimant.kind or "player",
		requestId = requestId,
		receiptId = o.orderId .. "-r1",
		plan = makePlan(eligible, need),
		gross = gross,
		fee = fee,
		net = net,
		startedAt = now,
		boot = self.bootId or L.boot,
	}
	if requestId ~= nil then
		o.requests[requestId] = true
	end
	history(o, now, "settling", claimant.id)
	self:event(L, "settle_started", o, { claimantId = claimant.id, units = need })
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", "nothing was taken: " .. tostring(err))
	end

	return self:drive(L, o)
end

-- Finishes a settlement from whatever state the game is in. Used by submit and by reconcile.
function SupplyContractsCore:drive(L, o)
	local s = o.settlement
	local cid = s.claimantId
	if not self.goods.online(cid) then
		return result(false, "pending_recovery", "delivery will finish when the supplier is online")
	end
	self.busy[o.orderId] = true
	local ok, r = pcall(function() return self:driveBody(L, o) end)
	self.busy[o.orderId] = nil
	if not ok then
		error(r, 0) -- a crash: the saved intent stays, reconcile() finishes it later
	end
	return r
end

function SupplyContractsCore:applyPlan(o, plan, verifyOnly)
	local taken, missing, completed = 0, 0, {}
	for _, p in ipairs(plan) do
		if self.goods.debit(o.claimant.id, o.orderId, p, o.qualify.template, verifyOnly) then
			taken = taken + p.take
			table.insert(completed, p)
		else
			missing = missing + p.take
		end
	end
	return taken, missing, completed
end

local function unresolved()
	return result(false, "pending_recovery", "delivery held for review: inventory debit could not be verified")
end

function SupplyContractsCore:driveBody(L, o)
	validateOrder(o, L.boot)
	local s = o.settlement
	local cid = s.claimantId
	local now = self.clock.now()
	local paidAlready = self.wallet.marker(cid, o.orderId) == s.receiptId

	-- The saved plan is the entire authorization. Never search for new stock on recovery. A unit counts as
	-- taken only with debit evidence in the claimant's wallet (or a debit made now). Earlier held units whose
	-- evidence was lost count as missing, so a torn save can never turn into a payout.
	local heldTaken, heldMissing, heldOk = self:applyPlan(o, o.heldGoods or {}, paidAlready)
	local taken, missing, newPlan = self:applyPlan(o, s.plan, paidAlready)
	local shortfall = heldMissing + missing

	if shortfall > 0 and not paidAlready then
		-- could not complete: keep the proven units on the order, nothing is paid yet, the supplier keeps the claim
		o.takenUnits = heldTaken + taken
		o.heldGoods = concat(heldOk, newPlan)
		o.settlement = nil
		if o.takenUnits > 0 then
			o.status = "held"
			history(o, now, "held", cid)
			self:event(L, "held", o, { claimantId = cid, takenUnits = o.takenUnits, missing = shortfall })
		else
			o.status = "claimed"
			o.claimExpiresAt = now + (self.config.claimMinutes or 30) * 60
			history(o, now, "rolled_back", cid)
			self:event(L, "rolled_back", o, { claimantId = cid, missing = shortfall })
		end
		local ok, err = self:save(L)
		if not ok then return result(false, "store_error", tostring(err)) end
		return result(false, o.status == "held" and "held" or "insufficient_stock",
			"the goods changed during delivery; " .. o.takenUnits .. " of " .. o.quantity .. " are kept on the order, nothing was paid yet",
			{ takenUnits = o.takenUnits })
	end

	-- 2. money (single per receipt via the marker)
	local state = paidAlready and "already" or self:payClaimant(L, o, cid, s.net, s.receiptId)

	-- 3. ledger
	o.escrow.remaining = 0
	o.escrow.fee = s.fee
	if state == "owed" then
		o.escrow.owed = s.net
	else
		o.escrow.paid = s.net
	end
	if s.fee > 0 then
		local feeAccount = self.config.feeAccount or "fees"
		L.accounts[feeAccount] = (L.accounts[feeAccount] or 0) + s.fee
	end
	o.takenUnits = o.quantity
	o.finalized = true
	o.receipt = {
		receiptId = s.receiptId,
		orderId = o.orderId,
		claimantId = cid,
		claimantName = s.claimantName,
		claimantKind = s.claimantKind,
		units = o.quantity,
		template = o.goods.template,
		gross = s.gross,
		fee = s.fee,
		net = s.net,
		payoutState = (state == "owed") and "owed" or "paid",
		settledAt = now,
		boot = self.bootId or L.boot,
		goods = concat(o.heldGoods, s.plan),
		saleKey = "supply:" .. o.orderId,
		shortfall = (shortfall > 0) and shortfall or nil,
	}
	L.income["supply:" .. o.orderId] = L.income["supply:" .. o.orderId] or
		{ source = "contract_delivery", amount = s.net, ref = s.receiptId, at = now }
	o.status = "settled"
	o.claimExpiresAt = nil
	history(o, now, "settled", cid)
	self:event(L, "settled", o, { receiptId = s.receiptId, claimantId = cid, claimantKind = s.claimantKind,
		net = s.net, fee = s.fee, units = o.quantity, payoutState = o.receipt.payoutState })
	o.settlement = nil
	o.confirmedBoot = nil
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	local payment = state == "owed" and ", owed " or ", paid "
	return result(true, "settled", "delivered " .. o.quantity .. " " .. (o.goods.label or "items") .. payment .. s.net,
		{ receipt = copy(o.receipt) })
end

-- Recovery -----------------------------------------------------------------------------------------------------

-- Finishes interrupted settlements and re-checks settled ones from an earlier boot (a crash can roll the game back
-- to its last save while the ledger file keeps the newer state). Call every worker tick; cheap when nothing to do.
-- Only orders whose supplier is online can be checked. Returns the list of results.
function SupplyContractsCore:reconcile()
	local L = self:load()
	local boot = self.bootId or L.boot
	local out = {}
	local ids = {}
	for id in pairs(L.orders) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local o = L.orders[id]
		if o.pendingClose then
			self:finishClose(L, o)
			local ok, err = self:save(L)
			table.insert(out, result(ok, ok and o.status or "store_error", err or o.status))
		elseif o.status == "settling" and not self.busy[id] and self.goods.online(o.settlement.claimantId) then
			table.insert(out, self:drive(L, o))
		elseif FINISHED[o.status] and o.receipt ~= nil and o.confirmedBoot == nil and (o.paymentBoot or o.receipt.boot) ~= boot
			and self.goods.online(o.receipt.claimantId) then
			table.insert(out, self:confirm(L, o, boot))
		end
		if self.storageError then break end
	end
	return out
end

-- A receipt is already a durable intent. Repair its effects in place, never
-- reopen a closed order, rebook income or issue a second settlement event.
function SupplyContractsCore:confirm(L, o, boot)
	validateOrder(o, L.boot)
	local rc = o.receipt
	local cid = rc.claimantId
	local paid = self.wallet.marker(cid, o.orderId) == rc.receiptId
	local _, shortfall = self:applyPlan(o, rc.goods, paid)
	if shortfall > 0 then
		if rc.shortfall ~= shortfall then
			rc.shortfall = shortfall
			self:event(L, "shortfall", o, { claimantId = cid, units = shortfall })
			assert(self:save(L))
		end
		return unresolved()
	end
	rc.shortfall = nil
	if paid and rc.payoutState == "owed" then
		local key = tostring(cid)
		local list = L.owed[key]
		for i, debt in ipairs(list) do
			if debt.receiptId == rc.receiptId then
				table.remove(list, i)
				if #list == 0 then L.owed[key] = nil end
				self:moveOwedToPaid(o, debt.amount)
				self:event(L, "owed_paid", o, { claimantId = cid, amount = debt.amount, receiptId = rc.receiptId })
				break
			end
		end
	end
	local replay = not paid and rc.payoutState == "paid" and rc.net > 0
	if replay then
		local state = self:payClaimant(L, o, cid, rc.net, rc.receiptId)
		if state == "owed" then
			o.escrow.paid, o.escrow.owed = 0, rc.net
			rc.payoutState = "owed"
		end
		o.paymentBoot = boot
		self:event(L, "replay", o, { receiptId = rc.receiptId, partial = rc.partial, shortfall = rc.shortfall })
	else
		o.confirmedBoot = boot
		self:event(L, "confirmed", o, { receiptId = rc.receiptId })
	end
	local ok, err = self:save(L)
	if not ok then return result(false, "store_error", tostring(err)) end
	if replay then
		return result(true, rc.partial and "replayed" or "settled", "payout recovered after restart",
			{ replayed = true, receipt = copy(rc) })
	end
	return result(true, "confirmed", "delivery confirmed after restart")
end

-- Cancel, expiry -----------------------------------------------------------------------------------------------

-- Closes a held order (some goods already taken): pays for the taken units pro rata, refunds the rest.
function SupplyContractsCore:closeHeld(L, o, why)
	local cid = o.claimant.id
	local part = math.floor(o.escrow.remaining * o.takenUnits / o.quantity)
	local receiptId = o.orderId .. "-p1"
	local state = "none"
	if part > 0 then
		if self.goods.online(cid) and self:applyPlan(o, o.heldGoods, true) == o.takenUnits then
			state = self:payClaimant(L, o, cid, part, receiptId)
		else
			L.owed[tostring(cid)] = L.owed[tostring(cid)] or {}
			table.insert(L.owed[tostring(cid)], { orderId = o.orderId, receiptId = receiptId, amount = part })
			state = "owed"
		end
		if state == "owed" then
			o.escrow.owed = o.escrow.owed + part
		else
			o.escrow.paid = o.escrow.paid + part
		end
	end
	o.receipt = {
		receiptId = receiptId, orderId = o.orderId, claimantId = cid, claimantName = o.claimant.name,
		claimantKind = o.claimant.kind, units = o.takenUnits, template = o.goods.template, gross = part, fee = 0,
		net = part, payoutState = (state == "owed") and "owed" or "paid", settledAt = self.clock.now(), partial = true,
		closedBy = why, boot = self.bootId or L.boot, goods = concat(o.heldGoods),
	}
	o.escrow.remaining = o.escrow.remaining - part
end

function SupplyContractsCore:refundRemaining(L, o)
	local r = o.escrow.remaining
	if r > 0 then
		L.accounts[o.escrow.account] = (L.accounts[o.escrow.account] or 0) + r
		o.escrow.refunded = o.escrow.refunded + r
		o.escrow.remaining = 0
	end
end

-- Bind the close reason before a partial credit. A crash must not let a
-- later delivery turn an already-paid -p1 into a fresh -r1.
function SupplyContractsCore:closeOrder(L, o, why, by)
	o.pendingClose = { reason = why, by = by, at = self.clock.now() }
	if o.status == "held" then assert(self:save(L)) end
	self:finishClose(L, o)
end

function SupplyContractsCore:finishClose(L, o)
	local intent = o.pendingClose
	if o.status == "held" then self:closeHeld(L, o, intent.reason) end
	self:refundRemaining(L, o)
	o.status, o.pendingClose = intent.reason, nil
	history(o, intent.at, o.status, intent.by)
	self:event(L, o.status, o, { by = intent.by, refunded = o.escrow.refunded })
end

-- Returns true if it changed the order (caller saves).
function SupplyContractsCore:expireOne(L, o, now)
	if o.pendingClose then
		self:finishClose(L, o)
		return true
	end
	local lapsed = false
	if o.status == "claimed" and (o.claimExpiresAt or 0) <= now then
		lapsed = true
		o.status = "open"
		o.claimant = nil
		o.claimExpiresAt = nil
		self:event(L, "claim_lapsed", o)
	end
	if (o.status == "open" or o.status == "claimed" or o.status == "held") and now > o.deadline then
		self:closeOrder(L, o, "expired")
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
	if self.busy[orderId] or o.status == "settling" then
		return result(false, "in_progress", "a delivery is being settled; try again")
	end
	if FINISHED[o.status] then
		return result(false, "already_" .. o.status, "order is already " .. o.status)
	end
	if o.pendingClose then return result(false, "in_progress", "close awaiting recovery") end
	self:closeOrder(L, o, "cancelled", by)
	local ok, err = self:save(L)
	if not ok then
		return result(false, "store_error", tostring(err))
	end
	return result(true, "ok", "cancelled", { receipt = copy(o.receipt) })
end

-- Read side (board, bots, reputation, news, journal) ---------------------------------------------------------

-- What the board shows: everything a reader may use, nothing it must interpret.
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
		deadline = o.deadline,
		secondsLeft = now and math.max(0, o.deadline - now) or nil,
		claimant = o.claimant and { id = o.claimant.id, name = o.claimant.name, kind = o.claimant.kind } or nil,
		claimExpiresAt = o.claimExpiresAt,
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

-- Events after seq (exclusive). Consumers keep their own last seq and act once per receiptId.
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
		local ok, err = pcall(validateOrder, o, L.boot)
		if not ok then table.insert(problems, id .. ": " .. tostring(err)) end
	end
	local debts = {}
	for cid, list in pairs(L.owed) do
		dense(list)
		for _, w in ipairs(list) do
			local o = L.orders[w.orderId]
			local rc = o and o.receipt
			if not rc or debts[w.orderId] or rc.receiptId ~= w.receiptId or tostring(rc.claimantId) ~= cid
				or rc.payoutState ~= "owed" or rc.net ~= w.amount or o.escrow.owed ~= w.amount then
				table.insert(problems, "invalid debt for " .. cid)
			end
			debts[w.orderId] = true
			if w.amount <= 0 then
				table.insert(problems, "owed " .. cid .. " non-positive")
			end
		end
	end
	for id, o in pairs(L.orders) do
		if o.escrow.owed > 0 and not debts[id] then
			table.insert(problems, "missing debt for " .. id)
		end
	end
	return #problems == 0, problems
end

return SupplyContractsCore
