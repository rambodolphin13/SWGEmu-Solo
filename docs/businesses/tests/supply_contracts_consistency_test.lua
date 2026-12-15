-- G6 supply contracts: consistency and crash-recovery checks that run against any module version.
-- SUPPLY-CONTRACTS-V2-DESIGN.md §14.1 and §17. Each case states an invariant ("after this sequence the bank is
-- 2,000", "every melon that left the inventory is counted on its order"). They FAIL on the v1 modules
-- (Solo 9ec243ac96) and must PASS on v2.
--
--   luarun docs/businesses/tests/supply_contracts_consistency_test.lua [modules dir] [only case]
--
-- Real code under test: config, core, ledger_file, supply_contracts (worker, request queue, adapters), journal.
-- Doubles: engine objects only. The world double keeps the CreditObject receipt map and the bank in one record
-- per player (as CreditObject.idl does), saves the world only between worker ticks (one tick is one task, see
-- design §2), and models the native calls of both versions (v1 debitSupplyItem, v2 debitSupplyPlan) on that
-- record. A restart drops screenplay memory and in-memory objects; the ledger files stay on disk.
local here = (arg and arg[0] or "docs/businesses/tests/x.lua"):match("^(.*)[/\\]") or "."
local dir = (arg[1] ~= nil and arg[1] ~= "") and arg[1] or (here .. "/../../../MMOCoreORB/bin/scripts/custom_scripts/businesses/supply_contracts")
local only = (arg[2] ~= nil and arg[2] ~= "") and arg[2] or nil
local T = dofile(here .. "/supply_world_double.lua")(dir)
local check, eq, give, units, fresh = T.check, T.eq, T.give, T.units, T.fresh
local attach, worldSave, crash, restart, boot, tick = T.attach, T.worldSave, T.crash, T.restart, T.boot, T.tick
local ledger, editLedger, submit, status, counted = T.ledger, T.editLedger, T.submit, T.status, T.counted
local STATE, now = T.STATE, T.getNow()

-- Cases ---------------------------------------------------------------------------------------------------------

local cases = {}
local function case(name, fn) table.insert(cases, { name = name, fn = fn }) end


-- SWG-026 round 3: an open order's quantity edited 10 -> 1 must never pay 2,000 for one melon.
case("terms-quantity", function()
	local ana = fresh()
	give(ana, 1)
	editLedger(function(L) L.orders["sc-00001"].quantity = 1 end)
	restart()
	submit(ana, "sc-00001")
	tick()
	eq(ana.bank, 0, "edited quantity pays nothing")
	print("  info worker running " .. tostring(T.running) .. (T.logs[1] and (": " .. T.logs[1]) or ""))
	eq(units(ana), 1, "melon kept")
end)

-- Drill B-tamper (sandbox): an order_created history event edited 10 -> 1 was accepted by restore validation.
case("terms-event-history", function()
	local ana = fresh()
	give(ana, 10)
	editLedger(function(L)
		for _, ev in ipairs(L.events) do
			if ev.type == "order_created" and ev.orderId == "sc-00001" then ev.quantity = 1 end
		end
	end)
	restart()
	check(not T.running, "a ledger whose term event differs from terms.log does not load")
	print("  info " .. tostring(T.logs[#T.logs]))
	submit(ana, "sc-00001")
	tick()
	eq(ana.bank, 0, "nothing paid while the ledger is refused")
	eq(units(ana), 10, "nothing taken")
end)

-- Drill B-tamper (sandbox): the escrow account balance raised by hand was accepted by restore validation.
case("account-raised", function()
	local ana = fresh()
	give(ana, 10)
	editLedger(function(L)
		for k, v in pairs(L.accounts) do L.accounts[k] = v + 50000 end
	end)
	restart()
	check(not T.running, "a ledger whose accounts and escrows do not add up to the funded total does not load")
	print("  info " .. tostring(T.logs[#T.logs]))
	submit(ana, "sc-00001")
	tick()
	eq(ana.bank, 0, "nothing paid while the ledger is refused")
end)

-- T-terms-2..5: the other terms fields.
for _, edit in ipairs({
	{ "payout", function(o) o.payout, o.escrow.amount, o.escrow.remaining = 4000, 4000, 4000 end, 10 },
	{ "damage", function(o) o.qualify.maxConditionDamage = 50 end, 10, 40 },
	{ "template", function(o) o.goods.template = "object/tangible/x.iff"; o.qualify.template = "object/tangible/x.iff" end, 10 },
	{ "fee", function(o) o.feeRate = 0.5 end, 10 },
}) do
	case("terms-" .. edit[1], function()
		local ana = fresh()
		for _ = 1, edit[3] do
			local it = give(ana, 1)
			it.damage = edit[4] or 0
		end
		editLedger(function(L) edit[2](L.orders["sc-00001"]) end)
		restart()
		submit(ana, "sc-00001")
		tick()
		check(ana.bank == 0 or ana.bank == 2000, "only the original terms can pay (bank " .. ana.bank .. ")")
		check(edit[1] ~= "damage" or ana.bank == 0, "damaged melons never qualify")
		check(edit[1] ~= "template" or ana.bank == 0, "other template never pays")
	end)
end

-- SWG-025 round 3: stacks 3 + 7, the 7 is traded away while the first debit runs; later the claimant brings 7
-- more and disconnects at each possible point of the second delivery. Every melon that left the inventory must be
-- counted on the order or paid for. Sweep the disconnect point.
case("disconnect-held", function()
	local outcomes = {}
	local worst
	for k = 0, 30 do
		local ana, ben = fresh()
		give(ana, 3)
		local seven = give(ana, 7)
		T.W.hooks.changed = function()
			if seven.parent == ana.inv then attach(seven, ben.inv) end
			T.W.hooks.changed = nil
		end
		submit(ana, "sc-00001")
		tick()
		worldSave()
		give(ana, 7)
		ana.offlineAfter = k
		submit(ana, "sc-00001")
		tick()
		ana.online, ana.offlineAfter = true, nil
		for _ = 1, 4 do tick() end
		local taken = 17 - 7 - units(ana) -- 3 + 7 + 7 given, 7 traded to Ben
		local paid = ana.bank == 2000
		local ok = (paid and taken == 10) or (not paid and ana.bank == 0 and counted("sc-00001") == taken)
		local s = status("sc-00001")
		outcomes[s] = (outcomes[s] or 0) + 1
		if not ok and not worst then
			worst = string.format("disconnect after %d checks: taken %d, counted %d, bank %d", k, taken,
				counted("sc-00001"), ana.bank)
		end
	end
	local list = {}
	for s, n in pairs(outcomes) do table.insert(list, s .. " x" .. n) end
	table.sort(list)
	print("  info end states: " .. table.concat(list, ", "))
	check(worst == nil, "no taken melon is lost at any disconnect point" .. (worst and (": " .. worst) or ""))
end)

-- Round 3: split 20 -> 10 and paid; an older binary resaves the world (the receipt map is dropped, the bank is
-- kept); the stack is refilled to 20; the new binary restarts. The bank must stay 2,000.
case("old-binary-resave", function()
	local ana = fresh()
	local stack = give(ana, 20)
	submit(ana, "sc-00001")
	eq(ana.bank, 2000, "paid once")
	eq(stack.n, 10, "split 20 -> 10")
	worldSave()
	T.running = false
	-- the older binary loads and resaves every wallet without the map
	for _, p in pairs(T.W.players) do p.receipts = {} end
	stack.n = 20 -- refilled by stacking, worker not T.running
	worldSave()
	boot()
	for _ = 1, 4 do tick() end
	eq(ana.bank, 2000, "never paid a second time")
	eq(stack.n >= 10, true, "refilled stack not debited again (" .. stack.n .. ")")
	print("  info sc-00001 " .. status("sc-00001"))
end)

-- Drill M2 (sandbox): the world is ahead of the ledger (supply state of an earlier backup restored over a later
-- world, or the ledger rolled back alone). A new delivery must not take goods against the old payment marker.
case("world-ahead", function()
	local ana = fresh()
	local function grab()
		local out = {}
		for _, n in ipairs({ "ledger.lua", "terms.log", "journal.lua", "requests.txt" }) do
			local f = io.open(T.STATE .. n, "rb")
			if f then out[n] = f:read("a"); f:close() end
		end
		return out
	end
	local before = grab()
	local stack = give(ana, 30)
	submit(ana, "sc-00001")
	eq(ana.bank, 2000, "paid once")
	eq(stack.n, 20, "30 -> 20")
	worldSave()
	T.running = false
	for n, data in pairs(before) do
		local f = assert(io.open(T.STATE .. n, "wb")); f:write(data); f:close()
	end
	boot()
	tick()
	submit(ana, "sc-00001")
	for _ = 1, 3 do tick() end
	eq(ana.bank, 2000, "never paid again")
	eq(stack.n, 20, "no goods taken against the earlier payment marker")
	print("  info sc-00001 " .. status("sc-00001"))
	local o = ledger().orders["sc-00001"]
	check(o.status == "review" and o.review.reason == "WORLD_AHEAD", "order held for review (WORLD_AHEAD)")
end)

-- The same with an earlier confirmed delivery for this claimant (store check confirmed in a later boot).
case("old-binary-resave-confirmed", function()
	local ana = fresh()
	for _ = 1, 10 do give(ana, 1) end
	submit(ana, "sc-00001")
	eq(ana.bank, 2000, "first order paid")
	restart()
	for _ = 1, 3 do tick() end
	local stack = give(ana, 20)
	local second
	for id, o in pairs(ledger().orders) do if o.status == "open" then second = id end end
	submit(ana, second)
	eq(ana.bank, 4000, "second order paid")
	worldSave()
	T.running = false
	for _, p in pairs(T.W.players) do p.receipts = {} end
	stack.n = 20
	worldSave()
	boot()
	for _ = 1, 4 do tick() end
	eq(ana.bank, 4000, "no third payment")
	print("  info sc-00002 " .. status("sc-00002") .. ", running " .. tostring(T.running))
end)

-- Round 3: a settled event relabelled before the journal ran. The journal must not advance past a receipt it never
-- recorded: either it records the receipt or the worker refuses the ledger and stops.
case("journal-relabel", function()
	local ana = fresh()
	for _ = 1, 10 do give(ana, 1) end
	SupplyContracts:requestSubmit(ana, "sc-00001")
	-- the journal runs at the end of the tick; relabel between the settlement and that run
	local sync = SupplyContractJournal.sync
	SupplyContractJournal.sync = function(j, e)
		editLedger(function(L)
			for _, ev in ipairs(L.events) do if ev.type == "settled" then ev.type = "held" end end
		end)
		SupplyContractJournal.sync = sync
		return sync(j, e)
	end
	tick()
	for _ = 1, 3 do tick() end
	local rows = SupplyContractJournal:read(ana.id)
	local state = SupplyContractsFileStore.new(STATE .. "journal.lua"):load() or { lastSeq = 0 }
	local L = ledger()
	check(#rows == 1 or (not T.running and state.lastSeq < L.seq),
		"receipt in the journal, or the worker refused the relabelled ledger (rows " .. #rows .. ", cursor " ..
		tostring(state.lastSeq) .. "/" .. L.seq .. ", running " .. tostring(T.running) .. ")")
end)

-- Round 3: an event with an unknown orderId must not stop every later journal run.
case("journal-bad-event", function()
	local ana = fresh()
	editLedger(function(L)
		L.seq = L.seq + 1
		table.insert(L.events, { seq = L.seq, at = now, type = "cancelled", orderId = "sc-09999" })
	end)
	restart()
	for _ = 1, 10 do give(ana, 1) end
	submit(ana, "sc-00001")
	for _ = 1, 3 do tick() end
	local rows = SupplyContractJournal:read(ana.id)
	check((#rows == 1 and ana.bank == 2000) or (not T.running and ana.bank == 0),
		"journal keeps working, or the worker refuses the ledger (rows " .. #rows .. ", bank " .. ana.bank .. ")")
end)

-- Crash recovery: SIGKILL after each ledger save and native call of a delivery, the world either saved after the
-- tick or not. At most one payment; every melon that left the inventory is counted or paid.
case("sigkill-sweep", function()
	local worst, runs = nil, 0
	for point = 1, 14 do
		for _, saved in ipairs({ false, true }) do
			local ana = fresh()
			for _ = 1, 4 do give(ana, 1) end
			give(ana, 6)
			worldSave()
			local calls, dead = 0, false
			local store = SupplyContractsFileStore.save
			local function count()
				if dead then error("SIGKILL", 0) end
				calls = calls + 1
				if calls == point then dead = true; error("SIGKILL", 0) end
			end
			SupplyContractsFileStore.save = function(s, l)
				if dead then error("SIGKILL", 0) end
				local ok, err = store(s, l)
				if s.path:find("ledger") then count() end
				return ok, err
			end
			T.W.hooks.changed = count
			T.W.hooks.lock = function() if dead then error("SIGKILL", 0) end end
			SupplyContracts:requestSubmit(ana, "sc-00001")
			tick()
			SupplyContractsFileStore.save = store
			T.W.hooks.changed, T.W.hooks.lock = nil, nil
			-- a task that died is never in a saved world (§2); a finished tick may or may not be
			if not (dead and saved) then
				if saved then worldSave() end
				crash()
				restart()
				for _ = 1, 4 do tick() end
				ana = T.W.players[11]
				runs = runs + 1
				local taken = 10 - units(ana)
				local ok = ana.bank <= 2000 and ((ana.bank == 2000 and taken == 10) or
					(ana.bank == 0 and counted("sc-00001") == taken))
				if not ok and not worst then
					worst = string.format("point %d saved %s: bank %d taken %d counted %d", point, tostring(saved),
						ana.bank, taken, counted("sc-00001"))
				end
			end
		end
	end
	check(worst == nil, "at most one payment and no lost melon over " .. runs .. " runs" ..
		(worst and (": " .. worst) or ""))
end)

-- A trade window open during settlement: nothing taken, nothing paid.
case("trade-open", function()
	local ana = fresh()
	for _ = 1, 10 do give(ana, 1) end
	ana.trading = true
	submit(ana, "sc-00001")
	tick()
	eq(ana.bank, 0, "nothing paid")
	eq(units(ana), 10, "nothing taken")
	ana.trading = false
	tick()
	tick()
	check(ana.bank == 0 or (ana.bank == 2000 and units(ana) == 0), "consistent after the trade closed")
end)

-- SWG-024 regression: restart with the same ledger and the previous world save pays once.
case("first-tick", function()
	local ana = fresh()
	for _ = 1, 10 do give(ana, 1) end
	worldSave()
	local before = T.lastSave
	submit(ana, "sc-00001")
	eq(ana.bank, 2000, "first delivery")
	T.lastSave = before
	crash()
	boot()
	local ana2 = T.W.players[11]
	SupplyContracts:requestSubmit(ana2, "sc-00002")
	tick()
	for _ = 1, 3 do tick() end
	eq(ana2.bank, 2000, "one payment after restart")
	eq(units(ana2), 0, "ten melons debited once")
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
T.finish("CONSISTENCY")
