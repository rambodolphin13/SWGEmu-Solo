-- G6 supply contracts v2 (option A): functional tests of the engine through the real core3 binding.
-- SUPPLY-CONTRACTS-V2-DESIGN.md §17. The v1 version of this file (Solo 9ec243ac96) tested v1 adapters
-- (debitSupplyItem, wallet markers, L.owed); v2 replaced those, so the v1 checks that still apply are ported here
-- and the v2 behaviour (held deliveries, pro-rata closes, owed receipts, amendments, reviews, request queue) is new.
-- Defects found by the reviews have their own fail-first cases in supply_contracts_consistency_test.lua.
--
--   luarun docs/businesses/tests/supply_contracts_test.lua [modules dir] [only case]
--
-- Doubles (shared with the consistency test): supply_world_double.lua.

local here = (arg and arg[0] or "docs/businesses/tests/x.lua"):match("^(.*)[/\\]") or "."
local dir = (arg[1] ~= nil and arg[1] ~= "") and arg[1] or (here .. "/../../../MMOCoreORB/bin/scripts/custom_scripts/businesses/supply_contracts")
local only = (arg[2] ~= nil and arg[2] ~= "") and arg[2] or nil
local T = dofile(here .. "/supply_world_double.lua")(dir)
local check, eq, give, units, fresh = T.check, T.eq, T.give, T.units, T.fresh
local attach, worldSave, crash, restart, boot, tick = T.attach, T.worldSave, T.crash, T.restart, T.boot, T.tick
local ledger, editLedger, submit, status, counted = T.ledger, T.editLedger, T.submit, T.status, T.counted
local STATE = T.STATE
local SEED = 20000
local MAXBANK = 2000000000

local cases = {}
local function case(name, fn) table.insert(cases, { name = name, fn = fn }) end

-- Helpers ------------------------------------------------------------------------------------------------------

local kitN = 0
local function kitLine(action, orderId, ...)
	kitN = kitN + 1
	local id = "kit-" .. kitN
	local extra = { ... }
	local f = assert(io.open(STATE .. "requests.txt", "a"))
	f:write(id .. "|" .. action .. "|" .. orderId .. "|0" .. (#extra > 0 and ("|" .. table.concat(extra, "|")) or "") .. "\n")
	f:close()
	return id
end
local function kit(action, orderId, ...)
	local id = kitLine(action, orderId, ...)
	tick()
	return SupplyContracts:result(id)
end
local function ask(p, action, orderId)
	local id = SupplyContracts:request(p, action, orderId)
	tick()
	return SupplyContracts:result(id)
end
local function stack(p, n) for _ = 1, n do give(p, 1) end end

-- Money never appears or disappears: accounts + escrow held/paid/owed = seed. Banks hold exactly what was paid.
local function conserved(what)
	local L = ledger()
	local total, paid = 0, {}
	for _, v in pairs(L.accounts) do total = total + v end
	for _, o in pairs(L.orders) do
		total = total + o.escrow.remaining + o.escrow.paid + o.escrow.owed
		if o.receipt and o.receipt.payoutState == "paid" then
			paid[o.receipt.claimantId] = (paid[o.receipt.claimantId] or 0) + o.receipt.net
		end
	end
	eq(total, SEED, what .. ": credits conserved")
	for id, p in pairs(T.W.players) do
		eq(p.bank - (p.extra or 0), paid[tostring(id)] or 0, what .. ": " .. p.name .. "'s bank equals paid receipts")
	end
	local ok, problems = SupplyContractsCore.audit(L)
	check(ok, what .. ": audit clean" .. (ok and "" or (" " .. table.concat(problems, "; "))))
end

local function openOrder()
	for id, o in pairs(ledger().orders) do if o.status == "open" then return id end end
end

-- A delivery where the second stack (7) is traded away after the first (3) is taken: held with 3 counted.
local function heldThree()
	local ana, ben = fresh()
	give(ana, 3)
	local seven = give(ana, 7)
	T.W.hooks.changed = function()
		if seven.parent == ana.inv then attach(seven, ben.inv) end
		T.W.hooks.changed = nil
	end
	submit(ana, "sc-00001")
	return ana, ben
end

-- Cases --------------------------------------------------------------------------------------------------------

case("happy-path", function()
	local ana = fresh()
	stack(ana, 10)
	eq(ask(ana, "submit", "sc-00001"), "settled", "delivery settles")
	eq(ana.bank, 2000, "paid the posted 2,000")
	eq(units(ana), 0, "ten melons taken")
	eq(status("sc-00001"), "settled/paid", "order settled")
	local L = ledger()
	local o = L.orders["sc-00001"]
	eq(ana.receipts[L.ledgerId .. "/stamp"], L.ledgerId, "store stamp written with the debit ([A-1])")
	eq(ana.receipts[L.ledgerId .. "/sc-00001/pay"] ~= nil, true, "payment marker on the wallet record")
	local proofs = 0
	for k in pairs(ana.receipts) do if k:find("/sc%-00001/a1/") then proofs = proofs + 1 end end
	eq(proofs, 10, "one proof per taken item")
	eq(#SupplyContractJournal:read(ana.id), 1, "receipt in the journal")
	check(openOrder() ~= nil, "keepOpen posted the next order")
	restart()
	for _ = 1, 3 do tick() end
	eq(ana.bank, 2000, "restart pays nothing more")
	eq(ledger().orders["sc-00001"].confirmedBoot ~= nil, true, "receipt confirmed in the next boot")
	eq(#SupplyContractJournal:read(ana.id), 1, "journal keeps one row")
	conserved("happy-path")
end)

case("stock-and-quality", function()
	local ana = fresh()
	stack(ana, 4)
	eq(ask(ana, "submit", "sc-00001"), "insufficient_stock", "4 of 10")
	eq(units(ana), 4, "nothing taken")
	for _ = 1, 6 do give(ana, 1).damage = 5 end
	eq(ask(ana, "submit", "sc-00001"), "wrong_quality", "damaged melons refused")
	local other = give(ana, 6)
	other.path = "object/tangible/food/foraged/foraged_fruit_s2.iff"
	eq(ask(ana, "submit", "sc-00001"), "wrong_quality", "other fruit never counts")
	eq(units(ana), 10, "still nothing taken")
	eq(ana.bank, 0, "nothing paid")
	ana.online = false
	eq(ask(ana, "submit", "sc-00001"), "offline", "offline claimant refused")
	conserved("stock-and-quality")
end)

case("claims", function()
	local ana, ben = fresh()
	stack(ana, 10)
	stack(ben, 10)
	eq(ask(ana, "claim", "sc-00001"), "ok", "Ana claims")
	eq(ask(ben, "submit", "sc-00001"), "claimed_by_other", "Ben cannot deliver on Ana's claim")
	eq(ask(ana, "release", "sc-00001"), "ok", "Ana releases")
	-- both deliver in the same tick: handled in order, one payment
	local a = SupplyContracts:requestSubmit(ana, "sc-00001")
	local b = SupplyContracts:requestSubmit(ben, "sc-00001")
	tick()
	eq(SupplyContracts:result(a), "settled", "first request settles")
	check(SupplyContracts:result(b) ~= "settled", "second does not (" .. SupplyContracts:result(b) .. ")")
	eq(ana.bank + ben.bank, 2000, "one payment")
	eq(units(ben), 10, "loser keeps the goods")
	conserved("claims")
end)

case("wallet", function()
	local ana = fresh()
	stack(ana, 10)
	ana.bank, ana.extra = MAXBANK - 100, MAXBANK - 100
	eq(ask(ana, "submit", "sc-00001"), "wallet_full", "a full bank is refused before anything is taken")
	eq(units(ana), 10, "nothing taken")
	ana.bank, ana.extra = 0, 0
	-- the bank fills while the delivery runs: the receipt is owed, not lost
	T.W.hooks.changed = function() ana.bank, ana.extra = MAXBANK - 100, MAXBANK - 100; T.W.hooks.changed = nil end
	eq(ask(ana, "submit", "sc-00001"), "settled", "delivery settles")
	eq(status("sc-00001"), "settled/owed", "receipt owed")
	eq(SupplyContracts:getOwedBalance(ana.id), 2000, "owed balance shown")
	restart()
	tick()
	eq(ana.bank, MAXBANK - 100, "still owed across a restart")
	ana.bank, ana.extra = 0, 0
	tick()
	eq(ana.bank, 2000, "the next reconcile pays the owed receipt once there is room")
	eq(status("sc-00001"), "settled/paid", "receipt paid")
	eq(ask(ana, "collect", ""), "nothing_owed", "second collect pays nothing")
	restart()
	for _ = 1, 3 do tick() end
	eq(ana.bank, 2000, "no second payment after restart")
	conserved("wallet")
end)

case("held-complete", function()
	local ana = heldThree()
	eq(status("sc-00001"), "held", "held with part of the goods")
	eq(counted("sc-00001"), 3, "three counted")
	eq(ana.bank, 0, "nothing paid yet")
	eq(ask(ana, "submit", "sc-00001"), "insufficient_stock", "needs 7 more")
	give(ana, 7)
	eq(ask(ana, "submit", "sc-00001"), "settled", "the rest completes the order")
	eq(ana.bank, 2000, "full payout once")
	eq(units(ana), 0, "ten taken in all")
	local o = ledger().orders["sc-00001"]
	eq(#o.receipt.attempts, 2, "receipt names both attempts")
	restart()
	for _ = 1, 3 do tick() end
	eq(ana.bank, 2000, "no second payment after restart")
	conserved("held-complete")
end)

case("held-other-supplier", function()
	local _, ben = heldThree()
	stack(ben, 10)
	eq(ask(ben, "submit", "sc-00001"), "claimed_by_other", "a held order stays with its supplier")
	conserved("held-other-supplier")
end)

for _, how in ipairs({ "cancelled", "expired" }) do
	case("held-" .. how, function()
		local ana = heldThree()
		if how == "cancelled" then
			eq(kit("cancel", "sc-00001"), "ok", "kit cancels a held order")
		else
			T.setNow(T.getNow() + 73 * 3600)
			tick()
		end
		tick()
		local o = ledger().orders["sc-00001"]
		eq(o.status, how, "closed")
		eq(o.receipt and o.receipt.receiptId, "sc-00001-p1", "pro-rata receipt -p1 ([A-5])")
		eq(o.receipt and o.receipt.net, 600, "3 of 10 pay 600, no fee")
		eq(ana.bank, 600, "paid")
		eq(o.escrow.refunded, 1400, "the rest goes back to the account")
		restart()
		for _ = 1, 3 do tick() end
		eq(ana.bank, 600, "paid once across a restart")
		eq(#SupplyContractJournal:read(ana.id), 1, "journal row for the partial receipt")
		conserved("held-" .. how)
	end)
end

-- Closing a held order reads the proofs (works offline); the -p1 receipt is owed until the claimant is back.
for _, crossBoot in ipairs({ false, true }) do
	case("held-cancel-offline" .. (crossBoot and "-later-boot" or ""), function()
		local ana = heldThree()
		ana.online = false
		if crossBoot then
			restart()
			tick()
		end
		eq(kit("cancel", "sc-00001"), "ok", "kit cancels")
		tick()
		eq(status("sc-00001"), "cancelled/owed", "closed from the proofs, receipt owed while offline")
		eq(ana.bank, 0, "nothing paid offline")
		ana.online = true
		for _ = 1, 2 do tick() end
		eq(status("sc-00001"), "cancelled/paid", "paid once the claimant is back")
		eq(ana.bank, 600, "pro-rata paid once")
		restart()
		for _ = 1, 3 do tick() end
		eq(ana.bank, 600, "still once after a restart")
		conserved("held-cancel-offline")
	end)
end

-- Held units with no proof and items absent cannot be read offline: the close waits for the claimant, then reviews.
case("held-cancel-unproven", function()
	local ana = heldThree()
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	ana.online = false
	worldSave()
	boot()
	tick()
	eq(kit("cancel", "sc-00001"), "ok", "cancel accepted")
	tick()
	local o = ledger().orders["sc-00001"]
	eq(o.status, "held", "close waits: the held units need the inventory")
	check(o.closing ~= nil, "close intent saved")
	ana.online = true
	for _ = 1, 2 do tick() end
	o = ledger().orders["sc-00001"]
	eq(o.status, "review", "unprovable held units go to review")
	eq(kit("resolve", "sc-00001", "pay-partial", "3 seen"), "cancelled", "pay-partial finishes the cancel")
	for _ = 1, 2 do tick() end
	eq(ana.bank, 600, "pro rata paid")
	conserved("held-cancel-unproven")
end)

case("cancel-open", function()
	local ana = fresh()
	eq(SupplyContracts:result(SupplyContracts:request(ana, "cancel", "sc-00001")), "", "queued")
	tick()
	eq(ledger().orders["sc-00001"].status, "open", "a player cannot cancel")
	eq(kit("cancel", "sc-00001"), "ok", "kit cancel")
	eq(ledger().orders["sc-00001"].escrow.refunded, 2000, "full refund")
	eq(kit("cancel", "sc-00001"), "already_cancelled", "second cancel refused")
	conserved("cancel-open")
end)

case("amend", function()
	local ana = fresh()
	eq(kit("amend", "sc-00001", "quantity=5,payout=1000"), "ok", "kit amends an open order")
	local L = ledger()
	local o = L.orders["sc-00001"]
	eq(o.terms.v, 2, "terms v2")
	eq(o.escrow.remaining, 1000, "escrow follows the new payout")
	eq(L.accounts["city:mos_eisley"], SEED - 1000, "difference returned to the account")
	local lines = 0
	for line in io.lines(STATE .. "terms.log") do if line:find("^sc%-00001|") then lines = lines + 1 end end
	eq(lines, 2, "terms.log keeps both versions")
	stack(ana, 5)
	eq(ask(ana, "submit", "sc-00001"), "settled", "5 now fill it")
	eq(ana.bank, 1000, "paid the amended 1,000")
	local id = openOrder()
	eq(ask(ana, "claim", id), "ok", "claim the next order")
	eq(kit("amend", id, "quantity=1"), "not_amendable", "claimed order cannot change")
	eq(kit("amend", "sc-00001", "payout=1"), "not_amendable", "settled order cannot change")
	eq(SupplyContracts:result(SupplyContracts:request(ana, "amend", id)), "", "queued")
	tick()
	eq(ledger().orders[id].terms.v, 1, "a player cannot amend")
	conserved("amend")
end)

-- A crash between the terms.log append and the ledger save leaves an unused line; the order stays on v1.
case("amend-torn", function()
	local ana = fresh()
	local save = SupplyContractsFileStore.save
	SupplyContractsFileStore.save = function(s, L)
		if s.path:find("ledger") and L.orders["sc-00001"] and L.orders["sc-00001"].terms.v == 2 then
			SupplyContractsFileStore.save = save
			error("SIGKILL", 0)
		end
		return save(s, L)
	end
	kitLine("amend", "sc-00001", "quantity=1,payout=1")
	tick()
	SupplyContractsFileStore.save = save
	crash()
	restart()
	check(T.running, "worker starts with the unused terms line")
	local o = ledger().orders["sc-00001"]
	eq(o.terms.v, 1, "order still v1")
	ana = T.W.players[11]
	give(ana, 1)
	eq(ask(ana, "submit", "sc-00001"), "insufficient_stock", "v1 quantity still applies")
	stack(ana, 9)
	eq(ask(ana, "submit", "sc-00001"), "settled", "v1 terms pay")
	eq(ana.bank, 2000, "2,000")
	conserved("amend-torn")
end)

case("terms-residue", function()
	local ana = fresh()
	local f = assert(io.open(STATE .. "terms.log", "a"))
	f:write("sc-00001|1|deadbeef|garbage\nhalf a line without newline")
	f:close()
	restart()
	check(T.running, "residue never stops the worker")
	stack(ana, 10)
	eq(ask(ana, "submit", "sc-00001"), "settled", "order pays from its valid line")
	eq(ana.bank, 2000, "2,000")
	-- the next append starts on a new line
	local id = openOrder()
	eq(kit("amend", id, "payout=1500"), "ok", "amend after residue")
	restart()
	check(T.running, "amended line parsed after the partial line")
	eq(ledger().orders[id].payout, 1500, "amended payout")
	conserved("terms-residue")
end)

case("queue", function()
	local ana = fresh()
	stack(ana, 10)
	local line = "req-1|submit|sc-00001|11\n"
	local f = assert(io.open(STATE .. "requests.txt", "a"))
	f:write("garbage\n" .. line .. line)
	f:close()
	tick()
	eq(ana.bank, 2000, "duplicate line paid once")
	local size = SupplyContracts:queueSize()
	eq(ledger().queue.offset, size, "position past every line, malformed ones included")
	-- the file is rotated and the same request appears again
	f = assert(io.open(STATE .. "requests.txt", "w"))
	f:write(line)
	f:close()
	restart()
	for _ = 1, 2 do tick() end
	eq(ana.bank, 2000, "a request ID is handled once across restarts and a shorter file")
	-- a half-written line waits
	f = assert(io.open(STATE .. "requests.txt", "a"))
	f:write("req-2|submit|")
	f:close()
	tick()
	eq(ledger().queue.offset, #line, "partial line not consumed")
	conserved("queue")
end)

-- Old-binary resave puts the paid order in review; the owner confirms it; nothing is paid twice.
case("review-confirm", function()
	local ana = fresh()
	local s = give(ana, 20)
	submit(ana, "sc-00001")
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	s.n = 20
	worldSave()
	boot()
	for _ = 1, 3 do tick() end
	eq(ledger().orders["sc-00001"].status, "review", "unprovable state held for review")
	eq(kit("resolve", "sc-00001", "hold", "x"), "not_allowed", "decision outside the proposals refused")
	eq(kit("resolve", "sc-00001", "reopen", "x"), "not_allowed", "reopen refused: a receipt exists")
	eq(ledger().orders["sc-00001"].review.decision, nil, "refused decision not kept")
	eq(SupplyContracts:result(SupplyContracts:request(ana, "resolve", "sc-00001")), "", "queued")
	tick()
	eq(ledger().orders["sc-00001"].status, "review", "a player cannot resolve")
	eq(kit("resolve", "sc-00001", "confirm-paid", "bank shows 2000"), "resolved", "owner confirms")
	eq(status("sc-00001"), "settled/paid", "settled")
	restart()
	for _ = 1, 3 do tick() end
	eq(ana.bank, 2000, "no second payment")
	eq(ledger().orders["sc-00001"].status, "settled", "stays settled")
	conserved("review-confirm")
end)

-- STORE_LOST freezes the claimant's other deliveries until the owner decides ([A-2]).
case("review-store-lost", function()
	local ana = fresh()
	stack(ana, 10)
	submit(ana, "sc-00001")
	restart()
	for _ = 1, 3 do tick() end
	local second = openOrder()
	stack(ana, 10)
	submit(ana, second)
	eq(ana.bank, 4000, "two orders paid")
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	worldSave()
	boot()
	for _ = 1, 3 do tick() end
	local reviewed
	-- SWG-140: two orders are in review here (sc-00001 INCONSISTENT, the second STORE_LOST) and only STORE_LOST
	-- freezes the supplier, so pick that one by reason; picking any review made the case pass or fail by pairs() order.
	for id, o in pairs(ledger().orders) do
		if o.status == "review" and o.review.reason == "STORE_LOST" then reviewed = id end
	end
	check(reviewed ~= nil, "lost receipt store found")
	local third = openOrder()
	stack(ana, 10)
	eq(ask(ana, "submit", third), "pending_review", "claimant frozen while in review")
	eq(units(ana), 10, "nothing taken while frozen")
	eq(kit("resolve", reviewed, "confirm-paid", "bank checked"), "resolved", "owner confirms")
	eq(ask(ana, "submit", third), "settled", "deliveries work again")
	eq(ana.bank, 6000, "third order paid once")
	restart()
	for _ = 1, 3 do tick() end
	eq(ana.bank, 6000, "nothing more after restart")
	conserved("review-store-lost")
end)

-- A held order whose counted units vanished from the proof store goes to review; pay-partial closes it pro rata.
case("review-pay-partial", function()
	local ana = heldThree()
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	worldSave()
	boot()
	for _ = 1, 3 do tick() end
	local o = ledger().orders["sc-00001"]
	eq(o.status, "review", "held order without its proofs goes to review")
	print("  info review " .. (o.review and o.review.reason or "?") .. " proposes " ..
		table.concat(o.review and o.review.proposed or {}, ","))
	local r = kit("resolve", "sc-00001", "pay-partial", "3 melons seen in the kitchen")
	check(table.concat(o.review.proposed, ","):find("pay-partial", 1, true) ~= nil, "held review offers pay-partial")
	eq(r, "cancelled", "pay-partial closes the order")
	for _ = 1, 2 do tick() end
	eq(ana.bank, 600, "3 of 10 paid")
	conserved("review-pay-partial")
end)

-- A decision saved before a crash is applied by the next reconcile.
case("decision-crash", function()
	local ana = fresh()
	local s = give(ana, 20)
	submit(ana, "sc-00001")
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	s.n = 20
	worldSave()
	boot()
	for _ = 1, 3 do tick() end
	local apply = SupplyContractsCore.applyDecision
	SupplyContractsCore.applyDecision = function() error("SIGKILL", 0) end
	kitLine("resolve", "sc-00001", "confirm-paid", "x")
	tick()
	SupplyContractsCore.applyDecision = apply
	crash()
	restart()
	for _ = 1, 3 do tick() end
	local o = ledger().orders["sc-00001"]
	eq(o.status, "settled", "decision applied after restart")
	eq(T.W.players[11].bank, 2000, "no second payment")
	conserved("decision-crash")
end)

case("readers", function()
	local ana = fresh()
	local v = SupplyContracts:getOrder("sc-00001")
	eq(v and v.status, "open", "view of an open order")
	eq(v and v.terms and v.terms.v, 1, "view shows the terms version")
	stack(ana, 10)
	submit(ana, "sc-00001")
	local evs = SupplyContracts:eventsSince(0)
	local settled = 0
	for _, e in ipairs(evs) do if e.type == "settled" then settled = settled + 1 end end
	eq(settled, 1, "one settled event")
	local f = io.open(STATE .. "status.json")
	local text = f and f:read("*a") or ""
	if f then f:close() end
	check(text:find('"schema":3', 1, true) ~= nil, "status.json carries schema 3")
	check(text:find('"ledgerId":"' .. T.LEDGER_ID .. '"', 1, true) ~= nil, "status.json carries the ledger ID")
end)

-- Offline time (goal 11 decision 2, owner 2026-12-18): deadlines, claims and the bots' grace day pause while the
-- server is stopped. getServerDowntime is the core3 binding (DirectorManager.cpp); only these cases define it.
local function withDowntime(fn)
	local DT = { total = 5000, tracking = true }
	getServerDowntime = function() return DT.total, DT.tracking end
	local ok, err = pcall(fn, DT)
	getServerDowntime = nil
	assert(ok, err)
end
local function stop(DT, seconds)
	T.setNow(T.getNow() + seconds)
	DT.total = DT.total + seconds
	restart()
	tick()
end

case("downtime-pauses-deadline-and-claim", function()
	withDowntime(function(DT)
		local ana = fresh()
		tick()
		local L = ledger()
		eq(L.downtimeAbsorbed, DT.total + 1, "first tick only syncs with the downtime clock")
		eq(L.orders["sc-00001"].pausedSeconds, nil, "nothing paused before any stop")
		local terms = L.orders["sc-00001"].deadline
		eq(ask(ana, "claim", "sc-00001"), "ok", "Ana claims")
		local claimUntil = ledger().orders["sc-00001"].claimExpiresAt
		stop(DT, 3 * 86400)
		local o = ledger().orders["sc-00001"]
		eq(o.status, "claimed", "a 3-day stop neither expires the 72 h order nor lapses the claim")
		eq(o.pausedSeconds, 3 * 86400, "the stop is paused")
		eq(o.deadline, terms, "the signed terms deadline is unchanged")
		eq(o.claimExpiresAt, claimUntil + 3 * 86400, "the claim moved by the stop")
		eq(SupplyContracts:getOrder("sc-00001").secondsLeft, 72 * 3600, "72 h left after the stop, as before it")
		tick()
		restart()
		tick()
		eq(ledger().orders["sc-00001"].pausedSeconds, 3 * 86400, "no second shift on later ticks or a restart without a stop")
		T.setNow(T.getNow() + 31 * 60)
		tick()
		eq(ledger().orders["sc-00001"].status, "open", "running time still lapses the claim")
		T.setNow(T.getNow() + 72 * 3600)
		tick()
		eq(ledger().orders["sc-00001"].status, "expired", "running time still expires the order")
		conserved("downtime-pause")
	end)
end)

case("downtime-clock-back-and-untracked", function()
	withDowntime(function(DT)
		fresh()
		tick()
		DT.total = DT.total - 100
		tick()
		eq(ledger().orders["sc-00001"].pausedSeconds, nil, "a lower total (older clock database) pauses nothing")
		eq(ledger().downtimeAbsorbed, DT.total + 1, "and resyncs")
		DT.tracking = false
		stop(DT, 86400)
		eq(ledger().orders["sc-00001"].pausedSeconds, nil, "no downtime clock this run: nothing paused")
		eq(ledger().downtimeAbsorbed, DT.total - 86400 + 1, "and the absorbed value is left alone")
		DT.tracking = true
		tick()
		eq(ledger().orders["sc-00001"].pausedSeconds, 86400, "the next run with a clock pauses the stop it missed")
	end)
end)

case("downtime-crash-before-save", function()
	withDowntime(function(DT)
		fresh()
		tick()
		T.setNow(T.getNow() + 86400)
		DT.total = DT.total + 86400
		boot() -- reloads core.lua, so the failing save is put in after it
		local real = SupplyContractsCore.save
		SupplyContractsCore.save = function() return false, "disk full" end
		tick()
		SupplyContractsCore.save = real
		eq(T.running, false, "the worker stops when the shifted ledger can't be saved")
		eq(ledger().orders["sc-00001"].pausedSeconds, nil, "a failed save shifts nothing")
		restart()
		tick()
		eq(ledger().orders["sc-00001"].pausedSeconds, 86400, "the next start pauses the stop once")
	end)
end)

case("downtime-amend-resets-pause", function()
	withDowntime(function(DT)
		fresh()
		tick()
		stop(DT, 3600)
		eq(ledger().orders["sc-00001"].pausedSeconds, 3600, "paused an hour")
		local newDeadline = T.getNow() + 10 * 3600
		eq(kit("amend", "sc-00001", "deadline=" .. newDeadline), "ok", "kit sets a new deadline")
		local o = ledger().orders["sc-00001"]
		eq(o.pausedSeconds, nil, "a new deadline is counted from now on")
		eq(SupplyContracts:getOrder("sc-00001").deadline, newDeadline, "the view shows the new deadline")
	end)
end)

-- Run --------------------------------------------------------------------------------------------------------

for _, c in ipairs(cases) do
	if not only or c.name == only then
		T.current = c.name
		print("\n== " .. c.name)
		local ok, err = pcall(c.fn)
		if not ok then
			check(false, "case raised: " .. tostring(err))
		end
	end
end
T.finish("SUPPLY V2")
