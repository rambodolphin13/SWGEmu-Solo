# Offline-time policy table (goal 11, first milestone)

Status: **owner approved all five decisions 2026-12-18** ("yes to all five, start with catch-up costs"; see
[Owner's answers](#owners-answers-2026-12-18)). Written by Claude, 2026-12-18, from the code and the live log.
The gaps below are now approved fixes; implementation status is at the end.

The owner approved the principle on 2026-12-10: a stopped server is **paused time for anything that costs you**, and
pays **at most a capped amount** for anything that earns. Answers and the first rule set are in
[OFFLINE-TIME-POLICY.md](../offline-time/OFFLINE-TIME-POLICY.md). This page lists every system that now moves with
time, including businesses v2 to v4, supply contracts and companion tasks, which came later. It checks each one against
the principle.

Two kinds of "offline":

- **Stopped**: the server is not running, so nothing runs while the wall clock moves on. Every system below is
  about this case.
- **Away**: the player is logged out while the server runs. That works as on live SWG and is out of scope, except
  where a row says so.

## How stopped time is measured

`managers/offline/DowntimeClock` (database `solo_clock`) records a heartbeat every 60 s. At boot it adds
`now - last heartbeat` to a running total of stopped time. Each system remembers how much of that total it has
already absorbed (`downtimeAbsorbed`), so every stop is counted once per object.

- **Clock moved back.** At boot it counts nothing. While running, the heartbeat follows the clock back.
- **Clock jumped forward.** A jump of more than 7 days while running counts as a stop, from the first read on and
  only once (Codex review fix). A smaller jump counts as **running time**.
- **Clock storage unavailable.** Nothing resets what it has absorbed; that run is billed as stock (SWG-003).
- **Crash.** Up to 60 s per stop (the time between the last heartbeat and the stop) is never billed.

Proof: unit test `DowntimeClockTest` (11 cases). On live, `core3.log` from 2026-12-13 06:46 to 2026-12-18 17:04
shows 38 boots. Each boot counted its stop once, and the total grew to 41 h 55 min, including stops of 11 h 3 min,
10 h 33 min and 19 h 27 min. `solo_clock` opened on every boot.

## Policy table

"Cap" means the most stopped time that can earn anything. "Clock back / forward" covers both the clock moving back
and a forward jump of 7 days or less while running. A forward jump of more than 7 days counts as a stop everywhere
that uses the clock. "Rollback" means a crash or a restore of an older world save.

| # | System | While stopped | Catch-up cap | Clock back / forward ≤ 7 d | Rollback or crash | Paused | Code | Proof |
|---|---|---|---|---|---|---|---|---|
| 1 | **Structure maintenance** (houses, factories, installations, city tax on them) | Nothing is billed. At the next update (the boot maintenance task or a status read), the maintenance clock moves forward by the stop | n/a: costs only | Back: bills 0 and keeps the last billed time, so nothing is billed twice (Codex fix). Forward: billed as running time | Stopped time is in `solo_clock`; the absorbed value is saved with the structure | Maintenance, decay, condemn and destroy timers | `structure/StructureObjectImplementation.cpp` `applyServerDowntime`, `updateStructureStatus` | `offline/maintenance-before` and `-after` (sandbox, 16 min stop billed 0); live log shifts every boot |
| 2 | **Harvesters, generators** (and the Resource Depot that sweeps them) | The hopper fills for **at most 48 h** of the stop. **No maintenance or power** is charged for any of it. *Decision 1 (live 2026-12-18 18:53): active harvesters and generators pay maintenance and power for the hours caught up (at most 48 h); the rest stays free* | **48 h**, `config.lua` `Core3.Offline.CatchUpHours` (decision 4, built 2026-12-18; was the C++ constant `HOPPER_DOWNTIME_CATCHUP`). Also limited by hopper size and the spawn's despawn | Back: no billing and no hopper fill until the clock catches up. Forward: running time (fills and pays) | Same as 1 | Maintenance and power | `installation/InstallationObjectImplementation.cpp` `applyServerDowntime` (`:276`), `updateMaintenance` | `offline/harvester-power-before`/`-after`: a fake 72 h stop gave 5,407 units against 5,405 expected with the cap. `offline/harvester-clock-read` (SWG-002, SWG-003) |
| 3 | **Factories** | Nothing is produced (stock: production runs on uptime). Upkeep and power are frozen (row 1) | n/a | As row 1 | As row 1 | Upkeep and power | as rows 1 and 2 | No scenario across a stop. The code path is shared with row 1 |
| 4 | **Player vendors** | Nothing: no maintenance and no merchant XP (150 an hour) | n/a | Back: counts 0 and keeps its timestamp. Forward: running time | Absorbed value saved on the vendor | Maintenance, XP, the 28-day empty clock and the 100-day strike clock | `tangible/components/vendor/VendorDataComponent.cpp` `applyServerDowntime` (`:441`) | **No scenario** (math in `DowntimeClockTest`) |
| 5 | **Bazaar and vendor listings** | Nothing: expiry, the deletion date and the listing's age all move forward by the stop | n/a | Back: listings expire later. Forward: running time | One system key, `KEY_LISTINGS`, in `solo_clock` | Expiry, deletion and age | `auction/AuctionManagerImplementation.cpp` `shiftListingForDowntime`, in `initialize` and in the `checkAuctions` jump path | **No scenario**. Live log at each boot: "6000 listings moved forward" |
| 6 | **Simulated bazaar buyer** (goal 16) | Nothing. Missed hourly passes are never made up. The first pass comes about 60 min after boot | None needed: no catch-up. Daily limits of 10 M in total and 1 M per account | Back across UTC midnight: **reopens the day's budget (SWG-133)**. Forward: running time | Daily counters are saved in questdata (`solo:simulatedBuyerDaily`) with each purchase | Listing age (row 5) | `AuctionManagerImplementation.cpp` `runSimulatedMarketBuyer`, `resetSimulatedBuyerDailyAccounting` (`:1261`, compared with `!=` at `:1359`, `:1619`) | `economy/bazaar-buyer-setup`, `bazaar-purchases`; restart check in `docs/economy/BAZAAR-LOOP.md` (counters kept); `SimulatedMarketLedgerTest` |
| 7 | **Businesses v2 to v4: income** (cantina, casino, troupe, clinic and the v4 customer types) | The first pass after boot earns income for **at most 48 h** of the stop, up to **2 x the daily cap**. **Upkeep, staff wages and landmark costs are frozen.** *Decision 1 (live 2026-12-18 18:53): upkeep is paid for the hours caught up; a business that is overdue or can't pay that upkeep catches up nothing (owner 2026-12-18)*. Upgrade builds count running time only. City tax takes 5 % of what is earned | **48 h** per pass, `config.lua` `Core3.Offline.CatchUpHours` (decision 4, built 2026-12-18; was Lua `BusinessConfig.downtimeCatchUpHours`). Passes run hourly, so each stop gets its own 48 h | Back: the pass counts nothing and restarts the business clock. Back across UTC midnight: **reopens the daily cap (SWG-133)**. Forward: running time (up to the daily cap each day) | `lastOperatedAt` is saved with the treasury, so a crash can't pay twice. Never synced, or no clock: the boot-time estimate, without resetting what was absorbed | Upkeep and upgrade builds | `tangible/business/BusinessManager.cpp` `operate` (`:2115`), `BusinessOperationsMath.h` `computeTimesFromClock`, `incomeAllowed` | `business/*-income` through the GM pass `simulate {bt} 0 72` (forced times, sandbox); `BusinessOperationsTest` (19). **No test across a real stop** |
| 8 | **Producing businesses** (Farm, Creature Ranch, Hunters' Guild, v4) and **supply links** between businesses | Units for at most 48 h of the stop go into the linked Resource Depot, with no upkeep (*decision 1, live 2026-12-18 18:53: with upkeep for those hours*). Linked buyers buy their share of the caught-up units, a credit transfer between treasuries | 48 h, as row 7 | As row 7 | As row 7 | Upkeep | `BusinessManager.cpp` `operate` (production), `deliverProduction`, `runSupply` (`:3465`) | `business/farm-income` (and the ranch and hunters' guild tests): a simulated 72 h stop with the depot linked delivers `produced 9600/9600` (48 h x 200 an hour). Corrected 2026-12-18: an earlier version of this page said production catch-up was untested |
| 9 | **G6 supply contracts** (Mos Eisley kitchen board) | **Order deadlines (72 h), claims (30 min) and the bot grace day (24 h) keep running**: the Lua worker uses `os.time` and does not read the downtime clock. *Decision 2 (live 2026-12-18 19:29): they pause. The worker reads the downtime clock (`getServerDowntime`), adds each stop to the order's `pausedSeconds` (the signed terms deadline is unchanged) and moves claims; the bots' grace day counts from `createdAt + pausedSeconds`* Orders that expire during a stop refund their escrow to the city pool; a held order pays the units already taken pro rata, then a new order opens (`keepOpen`) | None needed: nothing is earned while stopped | Back: deadlines and claims last longer. Forward: orders expire at once (refund) and a new one opens | `reconcile()` runs before any request after a restart or world rollback (SWG-024); receipts are kept on the wallet; world and ledger backups must stay matched | **Nothing** | `bin/scripts/custom_scripts/businesses/supply_contracts/core.lua` (deadline `:575`, claim `:685`), `supply_contracts.lua:221` (`clock = { now = os.time }`) | `supply/first-delivery` then `supply/after-restart` (sandbox); g6-restart 9/9 and g6-saved 8/8 in `SUPPLY-CONTRACTS-V1.md`. **No test of an order crossing its deadline during a stop** |
| 10 | **G2 companion timed tasks** (hunt, survey, crew missions) | The task clock (`task_end`, wall clock) keeps running. A task that ended while stopped settles when its owner logs in (`resumeTask`). The reward follows the **chosen length**, never the elapsed time | **8 h**: lengths are 30, 60, 120, 240 or 480 min | Back: the task takes longer (the end is fixed). Forward: it ends sooner with the same reward. An early recall's share is clamped to 0..1 | Journal `companion_tasks` (intents only); payout progress is saved with the world snapshot; 3 retries; safe against a restore | Nothing (bounded by design, rule 7) | `managers/companion/AccountCompanionManager.cpp` (dispatch `:4258`, `resumeTask` `:4293`, `finishTask` `:4405`), `CompanionTaskJournal.h` | `companion/payout-prepare` then `payout-recover` (tasks expired, clean save and restart), `payout-timer`, `crew-restart` (sandbox) |
| 11 | **Bank account tiers** (banking v1) | **Paid days keep running.** A Silver to Platinum tier (25,000 to 200,000 per 30 days) loses perk days while the server is off. On the next terminal use, one fee is taken, with no back-charges | n/a (no income; interest off) | Back: paid time lasts longer. Forward: the tier lapses sooner | Saved on the character (`SoloBank` `paidUntil`) | **Nothing**. *Decision 3 (live 2026-12-18 19:51): paid days pause; `SoloBank` `downtimeAbsorbed`* | `tangible/banking/BankingManager.cpp` `checkRenewal` (`:246`); `docs/banking/BANKING-V1.md` "Renewal, and time away" | `banking/basic` 10/10 (renewal and lapse not tested) |
| 12 | **Veteran rewards** | Nothing: counts days with a login (rule 6) | n/a | Back: counts nothing until the clock catches up. Forward: +1 day, once | Own database `solo_days_played` | Everything | `managers/offline/DaysPlayed.h`, `PlayerManagerImplementation.cpp:6033`, `:6246` | **No scenario** |
| 13 | **Jawa black market** | Nothing. The rotation (3 h, wall clock) is saved, so the next visit after a stop rotates as it would have while running. A restart does not restock | n/a | Back: the rotation lasts longer. Forward: it rotates sooner | Saved with `setQuestStatus` | n/a | `jawa_black_market_vendor.lua` (rule 9) | **No scenario** |
| 14 | **Living World, world events, buffs, missions, resource spawns** | Unchanged from the 12-07 survey: nothing persistent advances (Living World, events); buffs, missions and spawns expire (stock) | n/a | n/a | n/a | n/a | see [OFFLINE-TIME-POLICY.md](../offline-time/OFFLINE-TIME-POLICY.md) Part 1 | n/a |

## Gaps and inconsistencies

1. **Catch-up income with no sink (rows 2, 7 and 8).** Every earning catch-up is free of its running costs:
   - **Businesses.** A tier I cantina's 48 h catch-up can create up to 14,000 credits and destroy none. Had the server
     run those 48 h, it would have paid about 2,857 upkeep. On live, the 12-13 test cantina's GM catch-up pass logged
     `creditsCreated 13735` against 0 upkeep (`economy-ledger.jsonl`).
   - **Harvesters** fill 48 h without using power or maintenance.
   - **Producing businesses** grow 48 h of units without upkeep.

   **(suggested)** Make catch-up hours pay their running costs: charge upkeep, power and maintenance on the caught-up
   hours (`incomeSeconds - running`), so a stop never earns more than the same hours of running would. This also
   answers the 12-13 open question about harvester power.
2. **Two systems ignore the downtime clock where the principle says time should pause.**
   - **Supply contracts (row 9).** A 3-day stop expires every open order and loses any claim. The bot's grace day
     can pass while the server is off, so bots may get first pick after a long stop. No credits are lost (the escrow
     is refunded), but this breaks the rule 3 precedent for listings.
   - **Bank tiers (row 11).** Paid perk days run out while the server is off. That is a cost the player paid for,
     so it goes against the approved principle (SWG-134).

   **(suggested)** Give the supply worker a downtime key and shift `deadline`, `claimExpiresAt` and the grace day on
   boot, like listings. That needs a Lua binding for `DowntimeClock::takeDowntime`. Shift `paidUntil` by the stop when
   the tier is checked, keeping an absorbed value in `SoloBank` the way vendors do.
3. **A clock moved back across UTC midnight reopens daily caps (SWG-133).** Both the simulated buyer
   (`simulatedBuyerDay != currentDay`) and business income (`getIncomeToday`: `day == incomeDay ? ... : 0`) reset when
   the day number goes down. The result is a second 10 M buyer budget, or a second business cap, for the real hours
   that follow. **(suggested)** Reset only when the day is later than the saved day.
4. **Owner numbers live in two places.**
   - **48 h:** a C++ constant for harvesters and a Lua setting for businesses.
   - **7 days:** a C++ constant in `DowntimeClock`, plus Lua `clockJumpDays` for businesses. The Lua value matters
     only in the fallback path with no clock, so changing it in Lua alone changes almost nothing.

   **(suggested)** Use one setting for each, read by both. *Decision 4 (owner 2026-12-18, live 20:04): `config.lua`
   `Core3.Offline` `CatchUpHours = 48`, `ClockJumpDays = 7`, read once at startup by `DowntimeClock`; harvesters,
   generators and businesses take both from it. The `business_types.lua` keys are gone (setting them logs a warning). The Guide's business page shows the
   catch-up from the setting (`{catchUpHours}` in `pages.lua`, filled by `guide.lua` through the Lua function
   `getOfflineSettings`; built 2026-12-18, not live).*
5. **A forward clock jump of 7 days or less is normal running time** for every system: harvests, income (a daily cap
   per day), maintenance, and expiry of listings, orders and bank tiers. This follows the approved 7-day threshold.
   Listed so the owner knows that a clock set 6 days ahead equals 6 days of play.
6. **Clock-back handling differs, but both ways are safe.**
   - **Structures and vendors** keep a future timestamp and bill nothing until the clock catches up. The player gets
     that span free of upkeep, and a harvester makes nothing in it.
   - **Businesses** restart their clock and lose one pass interval.

   Neither creates anything twice. No change proposed.
7. **Test gaps.**
   - Businesses are tested only through a simulated stop, never a real one.
   - Vendors (rule 2), the listing shift (rule 3), veteran days (rule 6) and the Jawa rotation (rule 9) have no
     scenario; listings have live log lines only.
   - No supply order is tested crossing its deadline during a stop.
   - The path where clock storage is unavailable is proven in a sandbox only (SWG-003).

   **(suggested)** One sandbox scenario pair with `DevKit/swgkit/timeshift`, as for the harvester: a business with a
   farm and depot, a vendor and a listing, plus a supply order, all read before and after a fake 72 h stop.

## Owner decisions

1. **Catch-up costs (gap 1).** Should hours earned during a stop pay their running costs?
   - (a) Keep them free, as now.
   - (b) Charge upkeep, power and maintenance for the caught-up hours, so a stop earns at most what running would.
     *Suggested.*
   - (c) Keep them free but cut the cap, for example to 24 h.
2. **Supply contracts (gap 2).** Pause order deadlines, claims and the bot grace day during a stop, like listings?
   *Suggested: yes.*
3. **Bank tiers (gap 2).** Pause paid tier days during a stop? *Suggested: yes.*
4. **One setting each for 48 h and 7 days (gap 4)?** *Suggested: yes, low priority.*
5. **Standing rule for new background systems** (bot careers, shipments, investments and interest, which are next in
   goal 11's scope). They use `DowntimeClock`, freeze costs, earn at most 48 h per stop net of costs (if 1b), never
   create credits without a matching sink, and ship with a timeshift scenario. *Suggested as the checklist for
   anything new.*

## Owner's answers (2026-12-18)

"Yes to all five, start with catch-up costs." So:

1. **1b.** Hours earned during a stop pay their running costs: business upkeep (with staff wages and landmark costs)
   for income and production types, and maintenance and power for active harvesters and generators. A stop never
   earns more than the same hours of running would. Costs for hours that earn nothing stay frozen.
   - **Short treasury (owner 2026-12-18: "Catch up nothing").** A business already overdue, or whose treasury can't
     cover the upkeep for its running plus caught-up time, catches up nothing from the stop and pays only for the
     time the server ran.
   - Open (asked 2026-12-18, no answer yet): types that earn nothing from a stop (Mining Company, Manufacturing Works)
     pay no upkeep for any of it; the harvester time-shift test runs on a world from before supply contracts went live.
2. Supply contract deadlines, claims and the bots' first-day wait pause while the server is stopped.
3. Paid bank tier days pause while the server is stopped (SWG-134).
4. One setting each for the 48 h catch-up and the 7-day clock-jump limit.
5. Standing rule for new background systems: use `DowntimeClock`, freeze costs, earn at most 48 h per stop net of
   running costs, no credits without a matching sink, and a timeshift scenario before deploy.

## Implementation status

| Decision | State |
|---|---|
| 1 catch-up costs | **live 2026-12-18 18:53** (owner: "Deploy it live"; Claude). Restore point `20261218-185140-pre-offline-dec1-stopped`; Guide text committed, live at the next restart. Files: `BusinessOperationsMath.h`, `BusinessManager.cpp`, `DowntimeMath.h`, `InstallationObjectImplementation.cpp`, 4 unit tests (34/34 pass). Harvester, sandbox `claude-offline-h` (time-shift wrapper, 72 h stop, pre-supply world `20261217-193759`): hopper 0 to 6,222, power 19,999 to 18,799 (-1,200 = 25/h x 48 h), maintenance pool 2,999 to 1,559 (-1,440 = 30/h x 48 h); old code charged neither. The scenario checks only that it still runs; these numbers are compared by hand. Businesses, sandbox `claude-offline` (GM `simulate 0 72`): see the GOALS/ISSUES history for the per-scenario results. On live the only registered business is a Mining Company and no harvester or generator logged a catch-up, so the first live stop exercised none of the new billing; the sandbox results above are the evidence |
| 2 supply contracts | **live 2026-12-18 19:29** (restore point 20261218-192732-pre-offline-dec2-stopped; first live pause at the 19:51 restart: sc-00001 paused 116 s). Built and sandbox-tested by Claude, 2026-12-18. TEAM.md gives `custom_scripts/businesses/` to Claude; Codex (G6 reviews) is asked to review. Files: `DirectorManager.cpp` (Lua `getServerDowntime`), `supply_contracts/core.lua` (`absorbDowntime`, `dueAt`; the ledger keeps `downtimeAbsorbed`, saved with the shift; a new deadline by amend resets the pause), `supply_contracts.lua` (first in each tick), `buyer.lua` (grace), DevKit `supply_ledger.py` (report). Lua: settlement 247/247 with 27 new checks (a 3-day stop keeps a 72 h order and its claim; no double shift; clock back; no clock; failed save; amend), board 83/83 with 5 new (grace day after a 10 h stop), consistency 71/71; `review-store-lost` fails 3 checks in some runs with or without this change (SWG-140). Sandbox `claude-supply` (restore of live 19:04, core3 d9e9513d): first start synced (absorbed 152,337), then a real 3 min stop paused order sc-00001 by 196 s and moved its deadline by 196 s. Live needs a core3 build, script sync and restart with the owner's OK |
| 3 bank tiers | **live 2026-12-18 19:51** (restore point 20261218-195024-pre-offline-dec3-stopped; SWG-141, a suspected free extension of accounts that ran out before a stop, was a wrong alarm: unit test shows they still renew). Built by Claude, 2026-12-18; SWG-134. Files: `DowntimeMath.h` (`pauseFor`), `BankingManager.cpp/.h` (`pauseForDowntime` before the renewal check; `SoloBank` `downtimeAbsorbed`, synced whenever `setAccount` starts a period), `DowntimeClockTest` +1 (35/35 with BusinessOperations). DevKit scenarios `offline/bank-tier-before` / `-after`, time-shifted sandbox (restore 20261217-193759-pre-supply-stopped, because the supply guard refuses the time-shift wrapper on a world with supply state): Silver opened, 31-day stop, still 30 paid days, bank unchanged at 1,118,000, log shows the pause; 4/4 and 4/4. Control on the live (old) binary: renewed, 25,000 taken, the pause check fails. Live needs a core3 build and restart with the owner's OK |
| 4 one setting | **live 2026-12-18 20:04** (restore point 20261218-200302-pre-offline-dec4-stopped; live log reads 48 h / 7 days from the config). Built by Claude, 2026-12-18. Files: `config.lua` (`Core3.Offline` block), `DowntimeMath.h` (defaults, `catchUpSeconds`, `jumpSeconds`), `DowntimeClock.h/.cpp` (reads the block once; startup line names both values; SWG-139 boot wording fixed), `InstallationObjectImplementation.cpp` (hopper cap), `BusinessManager.cpp` (takes both from the clock, warns if the Lua keys are set), `business_types.lua` (keys removed), `DowntimeClockTest` +1 (37/37 with BusinessOperations). Sandbox `claude-dec4` (restore of live 19:52) with the live config, which has no `Offline` block: the clock read 48 h / 7 days, the business manager reported 48 h, no warning. Not tested: a changed value (the kit cannot put a config into a sandbox; the nested key style is the one `Core3.JTL.JTLEnabled` already uses on live). Live needs a core3 build, the scripts sync of `business_types.lua`, the config block (optional: without it the defaults apply) and the owner's OK |
| 5 standing rule | in force: applies to every new background system |
