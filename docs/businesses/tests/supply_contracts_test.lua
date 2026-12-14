-- Supply contracts v1 regression tests (docs/businesses/SUPPLY-CONTRACTS-V1.md, "Tests").
-- Run from the SWGEmu-Solo root with Lua 5.3:  lua5.3 docs/businesses/tests/supply_contracts_test.lua
-- Prints one line per check and a total; exits non-zero (error) when any check fails.

local here = (arg and arg[0] or "docs/businesses/tests/supply_contracts_test.lua"):match("^(.*)[/\\]") or "."
local root = here .. "/../../.."
local dir = root .. "/MMOCoreORB/bin/scripts/custom_scripts/businesses/supply_contracts/"

dofile(dir .. "config.lua")
dofile(dir .. "core.lua")
dofile(dir .. "ledger_file.lua")
local Core = SupplyContractsCore
local FileStore = SupplyContractsFileStore

-- Test framework ----------------------------------------------------------------------------------------------

local pass, fail = 0, 0
local groups = {}
local group = "?"

local function section(name)
	group = name
	groups[name] = groups[name] or { pass = 0, fail = 0 }
	print("\n== " .. name)
end

local function check(cond, what)
	if cond then
		pass = pass + 1
		groups[group].pass = groups[group].pass + 1
		print("  ok   " .. what)
	else
		fail = fail + 1
		groups[group].fail = groups[group].fail + 1
		print("  FAIL " .. what)
	end
end

local function eq(a, b, what)
	check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")")
end

-- World double: players, inventories, bank, markers --------------------------------------------------------

local MELON = "object/tangible/food/foraged/foraged_fruit_s1.iff"
local OTHER = "object/tangible/food/foraged/foraged_fruit_s2.iff"
local MAX = SupplyContractsConfig.maxCredits

local function newWorld()
	return { players = {}, items = {}, nextOid = 1000, crash = nil, ops = 0 }
end

local function addPlayer(w, cid, bank)
	w.players[cid] = { online = true, bank = bank or 0, markers = {} }
end

local function give(w, cid, template, count, damage)
	w.nextOid = w.nextOid + 1
	local oid = w.nextOid
	w.items[oid] = { owner = cid, template = template, count = count, damage = damage or 0 }
	return oid
end

local function units(w, cid, template)
	local n = 0
	for _, it in pairs(w.items) do
		if it.owner == cid and it.template == template then
			n = n + it.count
		end
	end
	return n
end

-- crash injection: w.crash = { op = "destroy" | "setCount" | "pay" | "payAfter" | "save", after = n }
local function maybeCrash(w, op)
	if w.crash ~= nil and w.crash.op == op then
		w.crash.after = (w.crash.after or 0) - 1
		if w.crash.after < 0 then
			w.crash = nil
			error("CRASH at " .. op, 0)
		end
	end
end

local function adapters(w)
	local goods = {
		online = function(cid)
			return w.players[cid] ~= nil and w.players[cid].online
		end,
		items = function(cid)
			local out = {}
			for oid, it in pairs(w.items) do
				if it.owner == cid then
					table.insert(out, { oid = oid, template = it.template, count = it.count, conditionDamage = it.damage })
				end
			end
			return out
		end,
		-- Mirrors LuaCreatureObject::debitSupplyItem. The proof lives in the same wallet map as the
		-- payment receipt (CreditObject.supplyReceipts), so losing the wallet record loses both.
		debit = function(cid, id, p, template, verifyOnly)
			local wallet = w.players[cid].markers
			local key = "debit:" .. id .. ":" .. p.oid
			local token = p.before .. "/" .. p.after
			local item = w.items[p.oid]
			if wallet[key] then
				local returned = item ~= nil and (p.after == 0 or item.count > p.after)
				return wallet[key] == token and not returned
			end
			if verifyOnly or wallet[id] then return false end
			local op = p.after == 0 and "destroy" or "setCount"
			maybeCrash(w, op)
			if w.hook then w.hook(op) end
			item = w.items[p.oid]
			if not item or item.owner ~= cid or item.template ~= template or
				item.damage ~= p.damage or item.count ~= p.before then return false end
			w.ops = w.ops + 1
			if p.after == 0 then w.items[p.oid] = nil else item.count = p.after end
			w.players[cid].markers[key] = token
			return true
		end,
		-- The pre-SWG-024 interface (check by count, then mutate by OID). Kept only so this file can run
		-- against the old core.lua and show which checks fail there. The current core never calls it.
		count = function(oid, cid)
			local it = w.items[oid]
			if it == nil then return nil end
			if it.owner ~= cid then return -1 end
			return it.count
		end,
		setCount = function(oid, n)
			maybeCrash(w, "setCount")
			w.ops = w.ops + 1
			if w.hook then w.hook("setCount") end
			w.items[oid].count = n
			return true
		end,
		destroy = function(oid)
			maybeCrash(w, "destroy")
			w.ops = w.ops + 1
			if w.hook then w.hook("destroy") end
			w.items[oid] = nil
			return true
		end,
	}
	local wallet = {
		canReceive = function(cid, amount)
			if w.walletOverride ~= nil then
				return w.walletOverride(cid, amount)
			end
			local p = w.players[cid]
			return p ~= nil and p.online and p.bank + amount <= MAX
		end,
		marker = function(cid, orderId)
			local p = w.players[cid]
			return p and p.markers[orderId] or nil
		end,
		pay = function(cid, amount, orderId, receiptId)
			maybeCrash(w, "pay")
			local p = w.players[cid]
			if p.bank + amount > MAX then
				return false
			end
			p.bank = p.bank + amount
			p.markers[orderId] = receiptId
			maybeCrash(w, "payAfter")
			return true
		end,
	}
	return goods, wallet
end

-- Memory store that goes through the real serializer, with crash injection on save.
local function memStore(w)
	local s = { text = "return " .. FileStore.serialize(Core.emptyLedger()), saves = 0, failNext = false }
	s.load = function()
		if s.text == nil then
			return nil
		end
		return assert(FileStore.parse(s.text, "mem"))
	end
	s.save = function(L)
		if s.failNext then
			s.failNext = false
			return false, "disk full"
		end
		maybeCrash(w, "save")
		s.text = "return " .. FileStore.serialize(L)
		s.saves = s.saves + 1
		return true
	end
	return s
end

local clock = { t = 1800000000 }
function clock.now() return clock.t end

local function engine(w, store, cfg)
	local goods, wallet = adapters(w)
	local e = Core.new({ store = store, goods = goods, wallet = wallet, clock = clock, config = cfg or SupplyContractsConfig })
	return e
end

-- A fresh setup: funded city account, one open order (10 melons, 2,000 credits). Returns w, store, e, orderId.
local function setup(opts)
	opts = opts or {}
	local w = newWorld()
	local store = memStore(w)
	local e = engine(w, store, opts.cfg)
	e:fund("city:mos_eisley", 20000, "seed")
	e:startBoot()
	local tpl = Core.copy(SupplyContractTemplates.mos_eisley_cantina_maroj)
	if opts.feeRate then
		tpl.feeRate = opts.feeRate
	end
	local r = e:createOrder(tpl, "test")
	assert(r.ok, r.message)
	return w, store, e, r.orderId
end

local function restart(w, store)
	local e = engine(w, store)
	e:startBoot()
	return e
end

local function ledger(store)
	return assert(FileStore.parse(store.text, "mem"))
end

local function auditOk(store)
	local ok, problems = Core.audit(ledger(store))
	return ok, table.concat(problems, "; ")
end

-- Money conservation: seed = city account + fees + escrow remaining + paid to players + owed.
local function conserved(w, store, seed, startBanks)
	local L = ledger(store)
	local total = 0
	for _, v in pairs(L.accounts) do
		total = total + v
	end
	for _, o in pairs(L.orders) do
		total = total + o.escrow.remaining
	end
	for _, list in pairs(L.owed) do
		for _, x in ipairs(list) do
			total = total + x.amount
		end
	end
	for cid, p in pairs(w.players) do
		total = total + p.bank - (startBanks[cid] or 0)
	end
	return total == seed, total
end

local function snapshot(w)
	return Core.copy({ players = w.players, items = w.items })
end

local function rollback(w, snap)
	w.players = Core.copy(snap.players)
	w.items = Core.copy(snap.items)
end

local A = { id = "101", name = "Ana", kind = "player" }
local B = { id = "202", name = "Bex", kind = "player" }
local BOT = { id = "303", name = "Lirava", kind = "bot" }

-- Tests -------------------------------------------------------------------------------------------------------

section("order record and funding")
do
	local w, store, e, id = setup()
	local L = ledger(store)
	local o = L.orders[id]
	eq(id, "sc-00001", "order id")
	eq(o.status, "open", "new order is open")
	eq(o.quantity, 10, "quantity from template")
	eq(o.qualify.template, MELON, "quality rule template")
	eq(o.qualify.maxConditionDamage, 0, "quality rule undamaged")
	eq(o.payout, 2000, "payout")
	eq(o.escrow.remaining, 2000, "payout escrowed")
	eq(L.accounts["city:mos_eisley"], 18000, "city account debited by the escrow")
	eq(o.deadline - o.createdAt, 72 * 3600, "deadline 72 h")
	local v = e:getOrder(id)
	eq(v.missing, 10, "view: missing units")
	eq(v.destination.cell, 1082877, "view: destination cell")
	eq(v.contact.name, "Cantina kitchen steward", "view: contact")
	local ok = auditOk(store)
	check(ok, "audit clean")
	local w2 = newWorld()
	local s2 = memStore(w2)
	local e2 = engine(w2, s2)
	e2:fund("city:mos_eisley", 1000)
	local r = e2:createOrder(SupplyContractTemplates.mos_eisley_cantina_maroj, "t")
	eq(r.code, "unfunded", "order the account cannot fund is refused")
	eq(ledger(s2).accounts["city:mos_eisley"], 1000, "refused order took no money")
end

section("happy path: one delivery, paid once")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 500)
	local s1 = give(w, "101", MELON, 4)
	local s2 = give(w, "101", MELON, 4)
	local s3 = give(w, "101", MELON, 5)
	local r = e:submit(id, A, "req-1")
	eq(r.code, "settled", "submit settles")
	eq(w.players["101"].bank, 2500, "bank +2000")
	eq(units(w, "101", MELON), 3, "10 melons taken, 3 left")
	check(w.items[s1] == nil and w.items[s2] == nil, "two full stacks destroyed")
	eq(w.items[s3].count, 3, "last stack reduced 5 -> 3")
	eq(w.players["101"].markers[id], id .. "-r1", "payment marker written")
	local L = ledger(store)
	eq(L.orders[id].status, "settled", "ledger settled")
	eq(r.receipt.receiptId, "sc-00001-r1", "receipt id")
	eq(r.receipt.units, 10, "receipt units")
	eq(r.receipt.net, 2000, "receipt net")
	eq(r.receipt.payoutState, "paid", "receipt paid")
	eq(L.income["supply:" .. id].source, "contract_delivery", "income booked once for the sale")
	check(auditOk(store), "audit clean")
	check(conserved(w, store, 20000, { ["101"] = 500 }), "credits conserved")
	local settledEvents = 0
	for _, ev in ipairs(e:eventsSince(0)) do
		if ev.type == "settled" then
			settledEvents = settledEvents + 1
		end
	end
	eq(settledEvents, 1, "one settled event for readers")
end

section("insufficient stock")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 6)
	local before = store.text
	local r = e:submit(id, A, "r")
	eq(r.code, "insufficient_stock", "6 of 10 refused")
	eq(r.have, 6, "reports have")
	eq(r.need, 10, "reports need")
	eq(units(w, "101", MELON), 6, "nothing taken")
	eq(w.players["101"].bank, 0, "nothing paid")
	check(store.text == before, "ledger unchanged")
	eq(ledger(store).orders[id].status, "open", "order still open")
end

section("wrong item")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", OTHER, 20)
	local r = e:submit(id, A, "r")
	eq(r.code, "insufficient_stock", "other fruit does not count")
	eq(r.have, 0, "have 0 melons")
	eq(units(w, "101", OTHER), 20, "other fruit untouched")
	eq(w.players["101"].bank, 0, "nothing paid")
end

section("wrong quality")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 5)
	local bad = give(w, "101", MELON, 5, 3)
	local r = e:submit(id, A, "r")
	eq(r.code, "wrong_quality", "damaged melons refused")
	eq(r.rejected, 5, "5 rejected")
	eq(units(w, "101", MELON), 10, "nothing taken")
	eq(w.players["101"].bank, 0, "nothing paid")
	give(w, "101", MELON, 5)
	r = e:submit(id, A, "r2")
	eq(r.code, "settled", "enough good ones: settles")
	eq(w.items[bad].count, 5, "damaged stack untouched")
	eq(w.players["101"].bank, 2000, "paid once")
end

section("cancellation")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	local r = e:cancel(id, "kit")
	eq(r.code, "ok", "open order cancelled")
	local L = ledger(store)
	eq(L.accounts["city:mos_eisley"], 20000, "escrow refunded to the city")
	eq(L.orders[id].escrow.refunded, 2000, "refund recorded")
	r = e:submit(id, A, "r")
	eq(r.code, "cancelled", "submit after cancel refused")
	eq(units(w, "101", MELON), 10, "nothing taken after cancel")
	eq(w.players["101"].bank, 0, "nothing paid after cancel")
	r = e:cancel(id, "kit")
	eq(r.code, "already_cancelled", "second cancel is a no-op")
	check(auditOk(store), "audit clean")

	-- cancel during a settlement (another thread's request arrives mid-delivery)
	local w2, store2, e2, id2 = setup()
	addPlayer(w2, "101", 0)
	give(w2, "101", MELON, 10)
	local mid
	w2.hook = function()
		w2.hook = nil
		mid = e2:cancel(id2, "kit")
	end
	r = e2:submit(id2, A, "r")
	eq(mid.code, "in_progress", "cancel during settlement refused")
	eq(r.code, "settled", "settlement completes")
	eq(e2:cancel(id2, "kit").code, "already_settled", "cancel after settlement refused")
	eq(w2.players["101"].bank, 2000, "paid once")
	check(conserved(w2, store2, 20000, {}), "credits conserved")
end

section("simultaneous claims")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	addPlayer(w, "202", 0)
	give(w, "101", MELON, 10)
	give(w, "202", MELON, 10)
	eq(e:claim(id, A).code, "ok", "A claims")
	eq(e:claim(id, B).code, "claimed_by_other", "B cannot claim while A holds it")
	eq(e:submit(id, B, "b1").code, "claimed_by_other", "B cannot submit while A holds it")
	eq(units(w, "202", MELON), 10, "B's goods untouched")
	clock.t = clock.t + 31 * 60
	eq(e:submit(id, B, "b2").code, "settled", "A's claim lapsed: B settles")
	eq(e:submit(id, A, "a1").code, "taken", "A gets 'taken', not paid")
	eq(units(w, "101", MELON), 10, "A's goods untouched")
	eq(w.players["101"].bank, 0, "A not paid")
	eq(w.players["202"].bank, 2000, "B paid once")

	-- two requests in the same worker pass, no claim: first wins, second changes nothing
	local w2, store2, e2, id2 = setup()
	addPlayer(w2, "101", 0)
	addPlayer(w2, "202", 0)
	give(w2, "101", MELON, 10)
	give(w2, "202", MELON, 10)
	local r1 = e2:submit(id2, A, "a")
	local r2 = e2:submit(id2, B, "b")
	eq(r1.code, "settled", "first request settles")
	eq(r2.code, "taken", "second request: taken")
	eq(units(w2, "202", MELON), 10, "second supplier keeps goods")
	eq(w2.players["202"].bank, 0, "second supplier not paid")

	-- interleaved: B's request runs while A's settlement is mid-way (re-entry from another thread)
	local w3, store3, e3, id3 = setup()
	addPlayer(w3, "101", 0)
	addPlayer(w3, "202", 0)
	give(w3, "101", MELON, 10)
	give(w3, "202", MELON, 10)
	local mid
	w3.hook = function()
		w3.hook = nil
		mid = e3:submit(id3, B, "b")
	end
	local r3 = e3:submit(id3, A, "a")
	eq(mid.code, "in_progress", "interleaved B: in_progress")
	eq(r3.code, "settled", "A settles")
	eq(units(w3, "202", MELON), 10, "B keeps goods")
	eq(w3.players["101"].bank + w3.players["202"].bank, 2000, "exactly one payout")
	check(conserved(w3, store3, 20000, {}), "credits conserved")
end

section("repeat submission (idempotent)")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 25)
	local first = e:submit(id, A, "same")
	eq(first.code, "settled", "first submit settles")
	local codes = {}
	for i = 1, 10 do
		local r = e:submit(id, A, (i % 2 == 0) and "same" or ("other-" .. i))
		codes[r.code] = (codes[r.code] or 0) + 1
		check(r.receipt and r.receipt.receiptId == first.receipt.receiptId, "repeat " .. i .. " returns the same receipt")
	end
	eq(codes.already_settled, 10, "10 repeats all already_settled")
	eq(w.players["101"].bank, 2000, "paid once")
	eq(units(w, "101", MELON), 15, "taken once")
	local L = ledger(store)
	local n = 0
	for _, ev in ipairs(L.events) do
		if ev.type == "settled" then
			n = n + 1
		end
	end
	eq(n, 1, "one settled event")
end

section("full wallet")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", MAX - 1000)
	give(w, "101", MELON, 10)
	local r = e:submit(id, A, "r")
	eq(r.code, "wallet_full", "bank cannot take 2000: refused")
	eq(units(w, "101", MELON), 10, "nothing taken")
	eq(w.players["101"].bank, MAX - 1000, "bank unchanged")
	eq(ledger(store).orders[id].status, "open", "order still open")

	-- room at the check, none at payment (another payout landed in between): payout waits in the ledger
	local w2, store2, e2, id2 = setup()
	addPlayer(w2, "101", 1000)
	give(w2, "101", MELON, 10)
	local calls = 0
	w2.walletOverride = function(cid, amount)
		calls = calls + 1
		if calls == 1 then
			return true
		end
		return false
	end
	r = e2:submit(id2, A, "r")
	eq(r.code, "settled", "goods delivered")
	eq(r.receipt.payoutState, "owed", "payout owed")
	check(r.message:find("owed 2000", 1, true) ~= nil, "deferred delivery tells the supplier it is owed")
	eq(w2.players["101"].bank, 1000, "not credited yet")
	eq(units(w2, "101", MELON), 0, "goods taken")
	local L = ledger(store2)
	eq(L.owed["101"][1].amount, 2000, "ledger owes 2000")
	check(conserved(w2, store2, 20000, { ["101"] = 1000 }), "credits conserved while owed")
	r = e2:collectOwed("101")
	eq(r.code, "wallet_full", "collect while still full: waits")
	eq(w2.players["101"].bank, 1000, "still not credited")
	w2.walletOverride = nil
	r = e2:collectOwed("101")
	eq(r.code, "ok", "collect with room pays")
	eq(w2.players["101"].bank, 3000, "credited 2000 once")
	eq(e2:collectOwed("101").code, "nothing_owed", "second collect: nothing owed")
	eq(w2.players["101"].bank, 3000, "no double payout")
	eq(ledger(store2).orders[id2].receipt.payoutState, "paid", "receipt now paid")
	check(auditOk(store2), "audit clean")
	check(conserved(w2, store2, 20000, { ["101"] = 1000 }), "credits conserved")
end

section("restart between delivery and acknowledgment")
do
	-- R1: crash before any goods were taken (intent saved)
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 4)
	give(w, "101", MELON, 6)
	w.crash = { op = "destroy", after = 0 }
	local ok = pcall(function() e:submit(id, A, "r") end)
	check(not ok, "R1 crash happened")
	eq(ledger(store).orders[id].status, "settling", "R1 ledger shows settling")
	eq(units(w, "101", MELON), 10, "R1 nothing taken before the crash")
	e = restart(w, store)
	local rs = e:reconcile()
	eq(#rs, 1, "R1 one order recovered")
	eq(rs[1].code, "settled", "R1 recovered to settled")
	eq(units(w, "101", MELON), 0, "R1 goods taken once")
	eq(w.players["101"].bank, 2000, "R1 paid once")
	eq(#e:reconcile(), 0, "R1 nothing left to do")
	check(conserved(w, store, 20000, {}), "R1 credits conserved")

	-- R2: crash after goods taken, before payment
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	w.crash = { op = "pay", after = 0 }
	ok = pcall(function() e:submit(id, A, "r") end)
	check(not ok, "R2 crash happened")
	eq(units(w, "101", MELON), 0, "R2 goods gone before the crash")
	eq(w.players["101"].bank, 0, "R2 not paid before the crash")
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "settled", "R2 recovered")
	eq(w.players["101"].bank, 2000, "R2 paid once")

	-- R3: crash after payment, before the ledger recorded it
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	w.crash = { op = "save", after = 0 }
	local savesBefore = store.saves
	-- the first save inside submit is the intent: let it pass, crash on the final one
	w.crash.after = 1
	ok = pcall(function() e:submit(id, A, "r") end)
	check(not ok, "R3 crash happened")
	eq(w.players["101"].bank, 2000, "R3 paid before the crash")
	eq(ledger(store).orders[id].status, "settling", "R3 ledger still settling")
	check(store.saves == savesBefore + 1, "R3 only the intent was saved")
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "settled", "R3 recovered")
	eq(w.players["101"].bank, 2000, "R3 not paid twice (marker)")
	eq(units(w, "101", MELON), 0, "R3 goods not taken twice")
	-- the supplier also presses submit again after the restart
	eq(e:submit(id, A, "r").code, "already_settled", "R3 repeat submit after restart: same receipt")
	eq(w.players["101"].bank, 2000, "R3 still paid once")
	check(conserved(w, store, 20000, {}), "R3 credits conserved")

	-- R4: settled, then the game rolled back to its last save (goods back, credits and marker gone)
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	local snap = snapshot(w)
	eq(e:submit(id, A, "r").code, "settled", "R4 settled")
	rollback(w, snap)
	eq(units(w, "101", MELON), 10, "R4 rollback restored goods")
	eq(w.players["101"].bank, 0, "R4 rollback removed credits")
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "settled", "R4 replayed")
	check(rs[1].replayed, "R4 marked as replay")
	eq(units(w, "101", MELON), 0, "R4 goods taken once")
	eq(w.players["101"].bank, 2000, "R4 paid once")
	eq(ledger(store).orders[id].receipt.receiptId, id .. "-r1", "R4 same receipt")
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "confirmed", "R4 next boot: confirmed")
	eq(w.players["101"].bank, 2000, "R4 still paid once")
	eq(#e:reconcile(), 0, "R4 nothing left")
	check(conserved(w, store, 20000, {}), "R4 credits conserved")

	-- R5a: the wallet was saved after the debit, before the payment (debit evidence survived)
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	w.crash = { op = "pay", after = 0 }
	pcall(function() e:submit(id, A, "r") end)
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "settled", "R5a replayed from debit evidence")
	eq(w.players["101"].bank, 2000, "R5a paid once")
	eq(units(w, "101", MELON), 0, "R5a no goods returned")

	-- R5b: torn save. The wallet record is from before the delivery (bank, receipt and debit evidence all
	-- gone) but the item deletion reached the database. Nothing proves the goods went to this order, so
	-- the receipt is quarantined: no payout, shortfall recorded, goods not invented. (SWG-024/025 trade-off:
	-- before, the missing item counted as taken and a lost or traded stack was paid.)
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	snap = snapshot(w)
	e:submit(id, A, "r")
	w.players = Core.copy(snap.players)
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "pending_recovery", "R5b quarantined, not replayed")
	eq(w.players["101"].bank, 0, "R5b no payout without debit evidence")
	eq(ledger(store).orders[id].receipt.shortfall, 10, "R5b shortfall recorded for review")
	eq(ledger(store).orders[id].confirmedBoot, nil, "R5b stays unconfirmed")
	eq(#restart(w, store):reconcile(), 1, "R5b re-checked on a later boot, still unpaid")
	eq(w.players["101"].bank, 0, "R5b still no payout")
	check(auditOk(store), "R5b audit clean")

	-- R6: nothing lost: the next boot only confirms
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	e:submit(id, A, "r")
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "confirmed", "R6 confirmed")
	eq(w.players["101"].bank, 2000, "R6 paid once")
	eq(#restart(w, store):reconcile(), 0, "R6 confirmed orders are not checked again")

	-- R7: supplier offline at restart: the order waits for them, nobody else can take it
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	addPlayer(w, "202", 0)
	give(w, "101", MELON, 10)
	give(w, "202", MELON, 10)
	w.crash = { op = "pay", after = 0 }
	pcall(function() e:submit(id, A, "r") end)
	w.players["101"].online = false
	e = restart(w, store)
	eq(#e:reconcile(), 0, "R7 offline supplier: nothing done")
	eq(e:submit(id, B, "b").code, "in_progress", "R7 another supplier cannot take it")
	eq(e:cancel(id, "kit").code, "in_progress", "R7 cannot cancel a delivery in flight")
	clock.t = clock.t + 100 * 3600
	e:expireAll()
	eq(ledger(store).orders[id].status, "settling", "R7 deadline does not expire a delivery in flight")
	w.players["101"].online = true
	rs = e:reconcile()
	eq(rs[1].code, "settled", "R7 finished on login")
	eq(w.players["101"].bank, 2000, "R7 paid once")
	eq(units(w, "202", MELON), 10, "R7 other supplier untouched")
	clock.t = clock.t - 100 * 3600

	-- R8: crash after part of the goods; the supplier sold the rest before recovery: held, then completed
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 4)
	local s2 = give(w, "101", MELON, 6)
	w.crash = { op = "destroy", after = 1 } -- first stack destroyed, crash on the second
	pcall(function() e:submit(id, A, "r") end)
	eq(units(w, "101", MELON), 6, "R8 4 taken before the crash")
	w.items[s2].owner = "999" -- traded away
	e = restart(w, store)
	rs = e:reconcile()
	eq(rs[1].code, "held", "R8 held with the taken units")
	local L = ledger(store)
	eq(L.orders[id].takenUnits, 4, "R8 4 units kept on the order")
	eq(w.players["101"].bank, 0, "R8 nothing paid yet")
	eq(e:submit(id, B, "b").code, "claimed_by_other", "R8 held order stays with its supplier")
	give(w, "101", MELON, 6)
	local r = e:submit(id, A, "r2")
	eq(r.code, "settled", "R8 remainder delivered")
	eq(w.players["101"].bank, 2000, "R8 full payout once")
	eq(units(w, "101", MELON), 0, "R8 only the remaining 6 taken")
	eq(#r.receipt.goods, 2, "R8 receipt lists both deliveries")
	check(conserved(w, store, 20000, {}), "R8 credits conserved")

	-- R9: held order cancelled: pays for the units already taken, refunds the rest
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 4)
	s2 = give(w, "101", MELON, 6)
	w.crash = { op = "destroy", after = 1 }
	pcall(function() e:submit(id, A, "r") end)
	w.items[s2].owner = "999" -- traded away before recovery
	e = restart(w, store)
	e:reconcile()
	r = e:cancel(id, "kit")
	eq(r.code, "ok", "R9 held order cancelled")
	eq(w.players["101"].bank, 800, "R9 paid 4/10 of 2000")
	eq(ledger(store).accounts["city:mos_eisley"], 19200, "R9 rest refunded")
	check(auditOk(store), "R9 audit clean")
	check(conserved(w, store, 20000, {}), "R9 credits conserved")

	-- R10: the ledger cannot be written: nothing happens in the game
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	store.failNext = true
	r = e:submit(id, A, "r")
	eq(r.code, "store_error", "R10 store error reported")
	eq(units(w, "101", MELON), 10, "R10 nothing taken")
	eq(w.players["101"].bank, 0, "R10 nothing paid")

	-- R11: crash while reducing a partial stack, then restart: the stack is reduced once
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	local big = give(w, "101", MELON, 15)
	w.crash = { op = "payAfter", after = 0 } -- credits and marker written, then crash
	pcall(function() e:submit(id, A, "r") end)
	eq(w.items[big].count, 5, "R11 stack reduced 15 -> 5")
	e = restart(w, store)
	e:reconcile()
	eq(w.items[big].count, 5, "R11 not reduced again")
	eq(w.players["101"].bank, 2000, "R11 paid once")
end

section("crash at every step (sweep)")
do
	-- every crash point x {no rollback, full rollback, credits-only rollback} x {fee 0, fee 10 %}
	local points = {}
	for _, op in ipairs({ "setCount", "destroy", "pay", "payAfter", "save" }) do
		for after = 0, 3 do
			table.insert(points, { op = op, after = after })
		end
	end
	local runs, good, quarantined = 0, 0, 0
	for _, fee in ipairs({ 0, 0.1 }) do
		for _, pt in ipairs(points) do
			for _, rb in ipairs({ "none", "full", "credits" }) do
				runs = runs + 1
				local w, store, e, id = setup({ feeRate = fee })
				addPlayer(w, "101", 100)
				give(w, "101", MELON, 3)
				give(w, "101", MELON, 4)
				give(w, "101", MELON, 6)
				local snap = snapshot(w)
				w.crash = { op = pt.op, after = pt.after }
				pcall(function() e:submit(id, A, "r") end)
				w.crash = nil
				if rb == "full" then
					rollback(w, snap)
				elseif rb == "credits" then
					w.players = Core.copy(snap.players)
				end
				for _ = 1, 2 do
					e = restart(w, store)
					e:reconcile()
				end
				local net = 2000 - math.floor(2000 * fee)
				local L = ledger(store)
				local o = L.orders[id]
				local bank, melons = w.players["101"].bank, units(w, "101", MELON)
				local fine
				if pt.op == "save" and pt.after == 0 then
					-- crash while saving the intent: nothing may have happened, the order is still open
					fine = o.status == "open" and bank == 100 and melons == 13
						and conserved(w, store, 20000, { ["101"] = 100 })
				elseif o.status == "settled" and bank == 100 + net and melons == 3 then
					fine = conserved(w, store, 20000, { ["101"] = 100 })
				elseif rb == "credits" then
					-- Torn save (wallet older than the item deletions): debit evidence is gone with the wallet.
					-- Acceptable only as a quarantine: never paid, never paid twice, no goods returned. Either the
					-- order went back to the supplier (escrow intact) or its receipt is unconfirmed with a shortfall.
					local back = (o.status == "claimed" or o.status == "held") and o.escrow.remaining == 2000
						and conserved(w, store, 20000, { ["101"] = 100 })
					local flagged = o.status == "settled" and o.receipt.shortfall ~= nil and o.confirmedBoot == nil
						and conserved(w, store, 20000 - net, { ["101"] = 100 })
					fine = bank == 100 and (back or flagged)
					if fine then quarantined = quarantined + 1 end
				end
				fine = fine and auditOk(store)
				if fine then
					good = good + 1
				else
					print(string.format("    sweep failure: fee %s op %s after %d rollback %s: status %s bank %d melons %d",
						tostring(fee), pt.op, pt.after, rb, L.orders[id].status, w.players["101"].bank, units(w, "101", MELON)))
				end
			end
		end
	end
	eq(good, runs, "every crash point: settled and paid once with 10 taken, (intent not saved) untouched, or (torn save) quarantined unpaid; credits conserved (" .. runs .. " runs)")
	print(string.format("    %d of %d torn-save runs ended quarantined (no wallet evidence), the rest paid once", quarantined, runs // 3))
end

section("fees and expiry of a held order")
do
	local w, store, e, id = setup({ feeRate = 0.1 })
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	local r = e:submit(id, A, "r")
	eq(r.receipt.fee, 200, "10 % fee")
	eq(w.players["101"].bank, 1800, "net paid")
	eq(ledger(store).accounts["fees:mos_eisley"], 200, "fee booked to the fee account")
	check(conserved(w, store, 20000, {}), "credits conserved with a fee")

	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 5)
	local s2 = give(w, "101", MELON, 5)
	w.crash = { op = "destroy", after = 1 }
	pcall(function() e:submit(id, A, "r") end)
	w.items[s2].owner = "999"
	e = restart(w, store)
	e:reconcile()
	eq(ledger(store).orders[id].status, "held", "held with 5 taken")
	clock.t = clock.t + 73 * 3600
	e:expireAll()
	local L = ledger(store)
	eq(L.orders[id].status, "expired", "held order expires")
	eq(w.players["101"].bank, 1000, "expiry pays 5/10 for the taken goods")
	eq(L.accounts["city:mos_eisley"], 19000, "rest refunded")
	check(auditOk(store), "audit clean")
	clock.t = clock.t - 73 * 3600

	-- rollback after a settlement while the bank is now full: the replayed payout waits as owed
	w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	local snap = snapshot(w)
	e:submit(id, A, "r")
	rollback(w, snap)
	w.players["101"].bank = MAX - 10
	e = restart(w, store)
	r = e:reconcile()[1]
	eq(r.code, "settled", "replay settles")
	L = ledger(store)
	eq(L.orders[id].receipt.payoutState, "owed", "payout now owed")
	eq(L.owed["101"][1].amount, 2000, "owed 2000")
	check(auditOk(store), "audit clean after owed replay")
	w.players["101"].bank = 0
	e:collectOwed("101")
	eq(w.players["101"].bank, 2000, "collected once")
end

section("deadline")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	clock.t = clock.t + 73 * 3600
	local r = e:submit(id, A, "r")
	eq(r.code, "expired", "late submit refused")
	eq(units(w, "101", MELON), 10, "nothing taken")
	eq(ledger(store).accounts["city:mos_eisley"], 20000, "escrow refunded on expiry")
	clock.t = clock.t - 73 * 3600
end

section("anti-double-income")
do
	local w, store, e, id = setup()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	e:submit(id, A, "r")
	local key = "supply:" .. id
	eq(e:claimIncome(key, "patron_sim", 240, "tick-1").code, "income_taken", "simulated patrons cannot book the same sale")
	eq(e:claimIncome(key, "employee", 240, "x").code, "income_taken", "a real employee cannot book it twice either")
	eq(e:claimIncome(key, "contract_delivery", 2000, id .. "-r1").code, "already_claimed", "the settlement's own claim is idempotent")
	eq(e:claimIncome("bar:sale-77", "employee", 30, "x").code, "ok", "first claim on a new sale wins")
	eq(e:claimIncome("bar:sale-77", "patron_sim", 30, "y").code, "income_taken", "second source on that sale refused")
end

section("bots and readers")
do
	local w, store, e, id = setup()
	addPlayer(w, "303", 0)
	give(w, "303", MELON, 10)
	local r = e:submit(id, BOT, "r")
	eq(r.receipt.claimantKind, "bot", "receipt records a bot supplier")
	local ev
	for _, x in ipairs(e:eventsSince(0)) do
		if x.type == "settled" then
			ev = x
		end
	end
	eq(ev and ev.claimantKind, "bot", "settled event records the kind")
	eq(ev and ev.receiptId, id .. "-r1", "event carries the receipt id")
	local later = e:eventsSince(ev.seq)
	eq(#later, 0, "eventsSince(seq) returns only newer events")
	eq(e:getOrder(id).receipt.receiptId, id .. "-r1", "board view shows the same receipt")
end

section("G6 recovery regressions")
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	e.wallet.pay = function() return false end
	eq(e:submit(id, A, "owed").receipt.payoutState, "owed", "delivery deferred")
	e = restart(w, store)
	e:reconcile()
	local saved = snapshot(w)
	eq(e:submit(id, A, "again").message, "this delivery is still owed", "duplicate reports outstanding debt")
	e:collectOwed(A.id)
	rollback(w, saved)
	e = restart(w, store)
	e:reconcile()
	e:collectOwed(A.id)
	eq(w.players[A.id].bank, 2000, "collection rolled back after owed confirmation: paid once")
	eq(ledger(store).orders[id].receipt.receiptId, id .. "-r1", "same receipt after collection recovery")
end
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	local original = give(w, A.id, MELON, 15)
	e:submit(id, A, "paid")
	w.items[original] = nil
	local fresh = give(w, A.id, MELON, 10)
	restart(w, store):reconcile()
	check(w.items[fresh] ~= nil, "paid partial stack: leave later purchase alone")
	eq(w.players[A.id].bank, 2000, "paid partial stack: no replay payment")
end
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	local original = give(w, A.id, MELON, 10)
	w.crash = {op = "destroy"}
	pcall(function() e:submit(id, A, "interrupted") end)
	w.items[original].count = 8
	local fresh = give(w, A.id, MELON, 10)
	w.crash = {op = "pay"}
	pcall(function() restart(w, store):reconcile() end)
	w.crash = nil
	restart(w, store):reconcile()
	restart(w, store):submit(id, A, "interrupted")
	check(w.items[fresh] ~= nil, "interrupted debit: no unplanned replacement")
	eq(units(w, A.id, MELON), 18, "changed original and new stack both intact")
end
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	w.hook = function() store.failNext = true end
	eq(e:submit(id, A, "disk").code, "store_error", "failed final save never acknowledged")
	w.hook = nil
	restart(w, store):reconcile()
	eq(w.players[A.id].bank, 2000, "final save failure recovers once")
end
do
	local path = os.tmpname()
	local fs = FileStore.new(path)
	assert(fs:save({v=1}))
	local open = io.open
	io.open = function() return nil, "permission denied", 13 end
	local ok = pcall(function() fs:load() end)
	io.open = open
	check(not ok, "access denied cannot initialize a new ledger")
	for _, stage in ipairs({"flush", "close"}) do
		io.open = function(...)
			local f = assert(open(...))
			return {
				write = function(_, ...) return f:write(...) end,
				flush = function() if stage == "flush" then return nil, "full" end return f:flush() end,
				close = function() f:close() if stage == "close" then return nil, "full" end return true end
			}
		end
		local saved = fs:save({v=2})
		io.open = open
		check(not saved and fs:load().v == 1, stage .. " failure preserves ledger")
	end
	local previousSync = syncSupplyFile
	syncSupplyFile = function() return false end
	check(not fs:save({v=3}) and fs:load().v == 1, "file sync failure preserves ledger")
	syncSupplyFile = function(name) return name == path .. ".tmp" end
	check(not fs:save({v=4}) and fs:load().v == 4, "directory sync failure after rename never acknowledged")
	syncSupplyFile = previousSync
	os.remove(path)
	os.remove(path .. ".tmp")
	local w, store, e = setup()
	local missing = engine(w, {load = function() return nil end})
	check(not pcall(function() missing:startBoot() end), "absent ledger requires explicit initialization")
	for _, key in ipairs({"schema", "seq", "nextOrder"}) do
		local bad = ledger(store)
		bad[key] = key == "nextOrder" and 1 or 0
		local old = store.text
		store.save(bad)
		check(not pcall(function() e:load() end), "reject invalid " .. key)
		store.text = old
	end
end

do
	-- A crash between the pro rata payment and final close must not permit
	-- completing the order under a different receipt.
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 4)
	local rest = give(w, A.id, MELON, 6)
	w.crash = {op = "destroy", after = 1}
	pcall(function() e:submit(id, A, "hold") end)
	w.items[rest].owner = B.id
	e = restart(w, store)
	e:reconcile()
	w.crash = {op = "payAfter"}
	pcall(function() e:cancel(id, "gm") end)
	give(w, A.id, MELON, 6)
	e = restart(w, store)
	e:reconcile()
	e:submit(id, A, "new")
	eq(ledger(store).orders[id].status, "cancelled", "partial close survives interrupted acknowledgment")
	eq(w.players[A.id].bank, 800, "one partial payment")
	eq(units(w, A.id, MELON), 6, "cannot deliver against interrupted close")
end

do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	e.wallet.pay = function() return false end
	e:submit(id, A, "defer")
	e = restart(w, store)
	w.crash = {op = "payAfter"}
	check(not pcall(function() e:collectOwed(A.id) end), "collection interrupted after credit")
	e = restart(w, store)
	e:reconcile()
	eq(e:collectOwed(A.id).code, "nothing_owed", "credit survived without ledger acknowledgment")
	eq(w.players[A.id].bank, 2000, "interrupted collection paid exactly once")
	local count = 0
	for _, event in ipairs(e:eventsSince(0)) do
		if event.type == "owed_paid" then count = count + 1 end
	end
	eq(count, 1, "one collection event")
end
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	local original = give(w, A.id, MELON, 15)
	e:submit(id, A, "paid")
	w.items[original].count = 15
	e = restart(w, store)
	e:reconcile()
	eq(w.items[original].count, 15, "paid receipt cannot debit replenished original OID")
	eq(ledger(store).orders[id].receipt.shortfall, 10, "ambiguous changed stack recorded")
end

section("G6 ownership and authorization")
do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	addPlayer(w, B.id)
	local oid = give(w, A.id, MELON, 10)
	w.hook = function() w.items[oid].owner = B.id end
	e:submit(id, A, "race")
	eq(units(w, B.id, MELON), 10, "trade winner retains goods")
	eq(w.players[A.id].bank, 0, "no credit for transferred stock")
end
do
	-- SWG-024 without relying on tick order: a world rollback restores the ten OIDs a settled order used
	-- (sidecar kept). A second order submitted before recovery must not take them; recovery debits them once.
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	for _ = 1, 10 do give(w, A.id, MELON, 1) end
	local snap = snapshot(w)
	eq(e:submit(id, A, "first").code, "settled", "SWG-024 first order settled")
	local second = e:createOrder(Core.copy(SupplyContractTemplates.mos_eisley_cantina_maroj), "test").orderId
	rollback(w, snap)
	e = restart(w, store)
	eq(e:submit(second, A, "second").code, "insufficient_stock", "SWG-024 restored OIDs stay reserved for the first order")
	e:reconcile()
	eq(w.players[A.id].bank, 2000, "SWG-024 one payout for one debit")
	eq(units(w, A.id, MELON), 0, "SWG-024 restored stock debited once")
	eq(ledger(store).orders[second].status, "open", "SWG-024 second order not settled")
	check(auditOk(store), "SWG-024 audit clean")
end
do
	-- Paid, then the final ledger save was lost and the item deletion rolled back while the wallet kept the
	-- receipt and debit evidence. Finish the settlement (no second payment) and flag the returned goods,
	-- instead of leaving the order in settling for ever (that would also block keepOpen).
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	local items = Core.copy(w.items)
	w.crash = { op = "save", after = 1 }
	pcall(function() e:submit(id, A, "r") end)
	w.items = items
	e = restart(w, store)
	e:reconcile()
	local o = ledger(store).orders[id]
	eq(o.status, "settled", "paid settlement with returned goods finishes")
	eq(o.receipt.shortfall, 10, "returned goods flagged for review")
	eq(w.players[A.id].bank, 2000, "returned goods: no second payment")
	eq(units(w, A.id, MELON), 10, "returned goods: not taken twice")
	local nextOrder = e:createOrder(Core.copy(SupplyContractTemplates.mos_eisley_cantina_maroj), "test").orderId
	eq(e:submit(nextOrder, A, "again").code, "insufficient_stock", "returned goods cannot fill another order")
end
for _, change in ipairs({"missing", "traded", "damaged", "substituted"}) do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	local oid = give(w, A.id, MELON, 10)
	local before = snapshot(w)
	e:submit(id, A, "before")
	rollback(w, before)
	if change == "missing" then w.items[oid] = nil
	elseif change == "traded" then w.items[oid].owner = B.id
	elseif change == "damaged" then w.items[oid].damage = 1
	else w.items[oid].template = "other" end
	restart(w, store):reconcile()
	eq(w.players[A.id].bank, 0, change .. ": no debit, no replay payment")
	eq(ledger(store).orders[id].confirmedBoot, nil, change .. ": unresolved")
end
for _, phase in ipairs({"receipt", "settlement"}) do
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	if phase == "settlement" then w.crash = {op = "destroy"} end
	pcall(function() e:submit(id, A, "before") end)
	local saved = ledger(store)
	w.players[A.id].bank, w.players[A.id].markers = 0, {}
	for _, field in ipairs({"net", "gross", "fee", "claimantId", "receiptId", "take", "duplicate"}) do
		local bad = Core.copy(saved)
		local proof = bad.orders[id][phase]
		local plan = proof.goods or proof.plan
		if field == "duplicate" then table.insert(plan, plan[1])
		elseif field == "take" then plan[1].take = 11
		else proof[field] = 1000000 end
		store.save(bad)
		check(not pcall(function() e:load() end), phase .. " rejects altered " .. field)
	end
end
do -- A settled event must agree with its receipt (a backup tamper drill once changed only the event's net).
	local w, store, e, id = setup()
	addPlayer(w, A.id)
	give(w, A.id, MELON, 10)
	e:submit(id, A, "before")
	local saved = ledger(store)
	check(pcall(function() e:load() end), "untouched settled event loads")
	for _, field in ipairs({"net", "fee", "units", "claimantId", "receiptId", "orderId"}) do
		local bad = Core.copy(saved)
		local found
		for _, ev in ipairs(bad.events) do
			if ev.type == "settled" then ev[field] = (field == "orderId") and "sc-99999" or 1000000 found = true end
		end
		check(found, "settled event present for " .. field)
		store.save(bad)
		check(not pcall(function() e:load() end), "settled event rejects altered " .. field)
	end
	store.save(saved)
end

section("ledger file")
do
	local path = os.tmpname()
	os.remove(path)
	local fs = FileStore.new(path)
	check(fs:load() == nil, "no file: no ledger")
	local data = { a = 1, b = "x\n\"y\"", c = { 1, 2, { d = true } }, big = 2000000000 }
	check(fs:save(data), "save")
	local back = fs:load()
	check(back.a == 1 and back.b == data.b and back.c[3].d == true and back.big == 2000000000, "round trip")
	local f = io.open(path .. ".tmp", "w")
	f:write("garbage")
	f:close()
	check(fs:load().a == 1, "leftover .tmp ignored")
	check(fs:save({ a = 2 }), "save over leftover .tmp")
	eq(fs:load().a, 2, "replaced")
	f = io.open(path, "w")
	f:write("return {")
	f:close()
	check(not pcall(function() fs:load() end), "unreadable ledger is an error, never a fresh start")
	os.remove(path)
	os.remove(path .. ".tmp")

	-- the whole engine on the real file store, across a restart
	path = os.tmpname()
	os.remove(path)
	local w = newWorld()
	addPlayer(w, "101", 0)
	give(w, "101", MELON, 10)
	local goods, wallet = adapters(w)
	local function fileEngine()
		local en = Core.new({ store = FileStore.new(path):adapter(), goods = goods, wallet = wallet, clock = clock,
			config = SupplyContractsConfig })
		en:startBoot()
		return en
	end
	assert(FileStore.new(path):save(Core.emptyLedger()))
	local e = fileEngine()
	e:fund("city:mos_eisley", 20000)
	local id = e:createOrder(SupplyContractTemplates.mos_eisley_cantina_maroj, "t").orderId
	w.crash = { op = "pay", after = 0 }
	pcall(function() e:submit(id, A, "r") end)
	e = fileEngine()
	local rs = e:reconcile()
	eq(rs[1] and rs[1].code, "settled", "file store: recovered after restart")
	eq(w.players["101"].bank, 2000, "file store: paid once")
	os.remove(path)
end

-- core3 binding smoke test, with doubles for the core3 Lua API -------------------------------------------------

section("core3 binding (API doubles)")
do
	local tmpdir = os.tmpname()
	os.remove(tmpdir)
	os.execute("mkdir -p " .. tmpdir)
	local objects, shared, sharedStr, events, logs = {}, {}, {}, {}, {}
	local function obj(t)
		objects[t.oid] = t
		return t
	end
	local inv = obj({ oid = 9001, children = {} })
	local player = obj({ oid = 101, player = true, bank = 0, spdata = {}, online = true, name = "Ana", slots = { inventory = inv } })
	local function addItem(template, count, damage)
		local it = obj({ oid = 9100 + #inv.children + 1, template = template, count = count, damage = damage or 0, parent = inv.oid })
		table.insert(inv.children, it)
		return it
	end
	local function removeChild(it)
		for i, c in ipairs(inv.children) do
			if c == it then
				table.remove(inv.children, i)
			end
		end
	end
	addItem(MELON, 7)
	addItem(MELON, 7)
	-- globals the binding uses
	ScreenPlay = { new = function(self, t) return setmetatable(t, { __index = self }) end }
	registerScreenPlay = function() end
	LT_LOG, LT_WARNING = 1, 2
	logLua = function(_, m) table.insert(logs, m) end
	getSceneObject = function(oid) return objects[tonumber(oid)] end
	readData = function(k) return shared[k] or 0 end
	writeData = function(k, v) shared[k] = v end
	readStringData = function(k) return sharedStr[k] or "" end
	writeStringData = function(k, v) sharedStr[k] = v end
	createEvent = function(ms, sp, fn) table.insert(events, fn) end
	readScreenPlayData = function(p, sp, k) return p.spdata[sp .. ":" .. k] or "" end
	writeScreenPlayData = function(p, sp, k, v) p.spdata[sp .. ":" .. k] = v end
	-- Core3 rebinds SceneObject on each lookup. A deleted ID can still resolve until later.
	local bound, deleted = nil, {}
	SceneObject = function(pointer)
		bound = pointer
		local o = pointer
		return {
			isPlayerCreature = function() return o.player == true end,
			getSlottedObject = function(_, s) return o.slots and o.slots[s] end,
			getContainerObjectsSize = function() return #o.children end,
			getContainerObject = function(_, i) return bound.children[i + 1] end,
			getObjectID = function() return o.oid end,
			getParentID = function() return o.parent or 0 end,
			getTemplateObjectPath = function() return o.template end,
			destroyObjectFromWorld = function() removeChild(o) o.parent = nil end,
			destroyObjectFromDatabase = function() deleted[o.oid] = true end,
		}
	end
	CreatureObject = function(o)
		return {
			getPlayerObject = function() return { ghostOf = o } end,
			getBankCredits = function() return o.bank end,
			-- Mirrors LuaCreatureObject::debitSupplyItem: the proof shares the wallet map with receipts.
			debitSupplyItem = function(_, id, oid, template, damage, before, after, verify)
				o.receipts = o.receipts or {}
				local key, transition = "debit:" .. id .. ":" .. oid, before .. "/" .. after
				local it = objects[oid]
				if o.receipts[key] then
					local returned = it ~= nil and (after == 0 and it.parent ~= nil or it.count > after)
					return o.receipts[key] == transition and not returned
				end
				if verify or o.receipts[id] or not it or it.parent ~= inv.oid or it.template ~= template or
					it.damage ~= damage or math.max(1, it.count) ~= before then return false end
				if after == 0 then
					removeChild(it)
					it.parent, deleted[oid] = nil, true
				else it.count = after end
				o.receipts[key] = transition
				return true
			end,
			getSupplyReceipt = function(_, id) return o.receipts and o.receipts[id] end,
			paySupplyContract = function(_, id, receipt, n)
				o.receipts = o.receipts or {}
				if o.receipts[id] then return o.receipts[id] == receipt end
				o.bank, o.receipts[id] = o.bank + n, receipt
				return true
			end,
			getFirstName = function() return o.name end,
			sendSystemMessage = function(_, m) o.lastMsg = m end,
		}
	end
	PlayerObject = function(g)
		return { isOnline = function() return g.ghostOf.online end }
	end
	TangibleObject = function(o)
		return {
			getUseCount = function() return o.count end,
			setUseCount = function(_, n) o.count = n end,
			getConditionDamage = function() return o.damage end,
		}
	end

	SupplyContractsConfig.dir = tmpdir .. "/"
	dofile(dir .. "supply_contracts.lua")
	local SC = SupplyContracts
	syncSupplyFile = function() return true end
	assert(FileStore.new(tmpdir .. "/ledger.lua"):save(Core.emptyLedger()))
	local realSave = FileStore.save
	FileStore.save = function(self, data)
		if data.boot == 1 then return false, "failed boot" end
		return realSave(self, data)
	end
	SC:start()
	eq(#events, 0, "no worker after failed boot")
	FileStore.save = realSave
	events = {}
	SC:start()
	eq(SC:engine():load().accounts["city:mos_eisley"], 20000, "seed and boot commit together")
	eq(#events, 1, "start schedules the tick")
	SC:tick() -- keepOpen creates the first order
	local orders = SC:listOrders()
	eq(#orders, 1, "keepOpen opened one order")
	local id = orders[1].orderId
	eq(orders[1].templateKey, "mos_eisley_cantina_maroj", "order from the Mos Eisley template")
	local L = FileStore.new(tmpdir .. "/ledger.lua"):load()
	eq(L.accounts["city:mos_eisley"], 18000, "seed funded once, escrow taken")

	local r1 = SC:requestSubmit(player, id)
	local r2 = SC:requestSubmit(player, id) -- double click
	SC:tick()
	eq(SC:result(r1), "settled", "first request settled")
	eq(SC:result(r2), "already_settled", "double click: already settled")
	eq(player.bank, 2000, "bank +2000 once")
	eq(player.spdata["SupplyContracts:paid:" .. id], id .. "-r1", "marker written on the character")
	local left = 0
	for _, c in ipairs(inv.children) do
		left = left + c.count
	end
	eq(left, 4, "14 melons -> 4 left")
	check(player.lastMsg ~= nil and player.lastMsg:find("Supply contract") ~= nil, "player told the result")
	SC:tick()
	eq(#SC:listOrders(), 2, "keepOpen opened the next order after settlement")

	-- a half-written request line waits for its newline
	local f = io.open(tmpdir .. "/requests.txt", "a")
	f:write("101-x|collect||101")
	f:close()
	SC:tick()
	eq(SC:result("101-x"), "", "partial line not handled yet")
	f = io.open(tmpdir .. "/requests.txt", "a")
	f:write("\n")
	f:close()
	SC:tick()
	eq(SC:result("101-x"), "nothing_owed", "completed line handled")

	-- restart of the server: same files, new shared memory, boot 2 confirms the delivery
	for oid in pairs(deleted) do objects[oid] = nil end
	shared, sharedStr = {}, {}
	SC:start()
	SC:tick()
	L = FileStore.new(tmpdir .. "/ledger.lua"):load()
	eq(L.boot, 2, "second boot recorded")
	eq(L.orders[id].confirmedBoot, 2, "delivery confirmed on boot 2")
	eq(player.bank, 2000, "no double payout after restart")
	-- SWG-014/015. Roll back the old PlayerObject marker independently of the CreditObject.
	local saved = FileStore.new(tmpdir .. "/ledger.lua")
	L.orders[id].confirmedBoot = nil
	assert(saved:save(L))
	player.spdata = {}
	SC:start()
	SC:tick()
	eq(player.bank, 2000, "bank survived without screenplay data: no duplicate")
	-- A surviving screenplay marker alone cannot prove a bank credit. Full world rollback: wallet record and
	-- both melon stacks are back as they were before the delivery, only the old marker survived.
	player.spdata["SupplyContracts:paid:" .. id] = id .. "-r1"
	player.bank, player.receipts = 0, {}
	inv.children = {}
	for _, oid in ipairs({ 9101, 9102 }) do
		local it = obj({ oid = oid, template = MELON, count = 7, damage = 0, parent = inv.oid })
		table.insert(inv.children, it)
	end
	assert(saved:save(L))
	SC:start()
	SC:tick()
	eq(player.bank, 2000, "marker alone: restore lost bank credit")
	eq(#inv.children, 1, "marker alone: restored stacks debited again, once")
	local st = io.open(tmpdir .. "/status.json"):read("*a")
	check(st:find('"orderId":"' .. id .. '"', 1, true) ~= nil, "status.json lists the order")
	check(st:find('"audit":{"ok":true', 1, true) ~= nil, "status.json audit ok")
	os.execute("rm -rf " .. tmpdir)
end

-- Summary -----------------------------------------------------------------------------------------------------

print("\n== Summary")
local names = {}
for k in pairs(groups) do
	table.insert(names, k)
end
table.sort(names)
for _, k in ipairs(names) do
	print(string.format("  %-45s %3d pass %3d fail", k, groups[k].pass, groups[k].fail))
end
print(string.format("TOTAL %d pass, %d fail", pass, fail))
if fail > 0 then
	error("supply contracts tests failed", 0)
end
