# Offline-time policy (GOALS.md goal 11): draft for the owner

Status: **policy approved by the owner 2026-12-10** (see "Owner's answers" at the end); not implemented.
Drafted by Claude, 2026-12-07. Part 1 is what the code does today, read from the source
(nothing was changed). Part 2 proposes a rule per system; each row needs the owner's yes, no or change before any
code is written. Two kinds of "offline": the **server stopped** (nothing runs; wall-clock time still passes) and the
**player logged out** while the server runs.

## Part 1: what happens today

"Wall" = a timestamp saved in the database, so stopped time counts. "Uptime" = an in-memory timer, lost at shutdown.
"Memory" = screenplay shared data (`readData`/`writeData`), wiped at every restart. Paths are under `MMOCoreORB/`.

| System | Clock | Server stopped, then started | Player logged out | Risk | Stock or solo |
|---|---|---|---|---|---|
| Harvesters, generators | wall | Full catch-up, capped by hopper space, maintenance, power and the spawn's despawn time | Same | Bounded | stock (`InstallationObjectImplementation.cpp`) |
| Factories | uptime | No production for the downtime, but maintenance and power for all of it are charged at the first tick (can stop the factory) | Keeps producing | Downtime costs upkeep, makes nothing | stock timing; speed and crate size are solo |
| Structure maintenance (houses, installations) | wall | All downtime charged, no cap. When the pool is empty, a week of upkeep comes from the bank; when that fails, condition decays: installations destroyed after 28 days in debt, buildings condemned then destroyed after 30 | Same | **A long stop can destroy structures and their contents at the first boot** | stock (`StructureObjectImplementation.cpp`, `StructureMaintenanceTask.cpp`) |
| Player vendors | wall | Maintenance drained for all downtime. **Merchant XP of 150 x hours since the last update, no cap** (`VendorDataComponent.cpp:419`, checked). Empty 28 days: vendor deleted; on strike 100 days: deleted | Same | Unlimited XP; deletions after long stops | stock |
| Bazaar and vendor listings | wall | Listings expire (bazaar 7 days, vendor 30) and are deleted with the item 7 or 30 days later | Same | Unclaimed items lost after long stops | stock (`AuctionManagerImplementation.cpp`) |
| Simulated bazaar buyer | hourly uptime task, UTC day budget | No catch-up for missed days. Listing age keeps growing, so the buy chance jumps after a stop (3% -> 25% at 3 days). System listings refilled to about 6,000 at start | Buys listings older than 2 h | Daily caps (10M a day, 1M per account) are kept in memory only, so **every restart resets them** (see `docs/economy/BAZAAR-LOOP.md`) | solo (8edb91c64e) |
| Companion timed tasks | wall (`task_end`) | Tasks that ended during downtime settle when the owner logs in; the reward follows the chosen length, not elapsed time | Timer settles it; owner told if online | Bounded | solo |
| Veteran rewards | wall (account age) | **Milestones are days 1-12, then one more every day** (`player_manager.lua:73-75`, checked; stock is 90-day steps). A stopped week banks about 7 claims | Same | Grows with downtime, no cap | solo milestones (0d21b75eb5) |
| Jawa black market | wall, state in memory | **Every restart makes a new rotation with full stock** | Rotates when next visited (3 h) | Restock by restarting | solo |
| World events | uptime, state in memory | A running event vanishes; nothing scheduled, so nothing to catch up | Rewards only to online participants | None (events are started by hand) | solo |
| Life Day | date checked at start | Spawns only if the server starts in December; gift flag per character per year is saved | | None | stock + solo fix |
| Living World | local wall clock, stateless | Nothing to catch up; residents are never saved; `lw pause` is lost (by design, spec 11.1) | Venues sleep | None; player memory counts days by date, so it includes downtime | solo |
| Buffs, missions | wall | Buffs and missions run out during downtime | Same | Loss only | stock |
| Resource spawns | wall | Spawns expire during downtime and new ones appear at the first boot; a harvester on an expired spawn stops | Same | Harvester stops after a long stop | stock |

Clock changes: every wall-clock system above trusts the system clock. Moving the clock forward triggers all
catch-ups at once (maintenance, vendor XP, veteran milestones); moving it back gives negative elapsed time
(harvesters clamp at 0, companion lockouts get longer, daily keys repeat).

## Part 2: proposed rules (owner decides)

Principle (suggested): **a stopped server is paused time for anything that costs you, and earns at most a capped
amount for anything that pays you.** Logged-out time on a running server behaves as on live SWG.

| # | System | Proposed rule | Why |
|---|---|---|---|
| 1 | Structure maintenance | Downtime does not count: on start, move every structure's `lastMaintenanceTime` forward by the time the server was down | Coming back after a holiday should never cost a house |
| 2 | Vendor maintenance and merchant XP | Downtime does not count for either (same shift as rule 1). Logged-out time on a running server stays stock | Removes the unlimited XP and the drain together |
| 3 | Listing expiry and deletion | Downtime does not count (shift `expireTime` the same way) | Items you left for sale don't vanish while the server was off |
| 4 | Harvesters | Keep today's catch-up, but cap it at N hours (suggest 48) | A harvester is the one "work while away" reward people expect; the cap stops a month-long stop filling every hopper |
| 5 | Factories | Leave as stock but charge no upkeep for downtime (rule 1 shift) | Today they pay for time they can't use |
| 6 | Veteran rewards | Count days the server ran (or days you logged in), not calendar days | Downtime shouldn't bank rewards |
| 7 | Companion tasks | Keep as is (bounded, settles at login) | Already fair |
| 8 | Simulated bazaar | Keep the daily caps; don't let listing age include downtime (use the shifted times) | Avoids a buying burst after every stop |
| 9 | Jawa black market | Save the rotation (on the vendor or in a small table) so a restart doesn't restock | Restart shouldn't be a cheat |
| 10 | Living World, events | Keep as is: nothing persistent advances | Nothing to exploit |
| 11 | Clock guard | Save "last seen running" time on every save; on start, if the clock went backwards, log a warning and treat elapsed time as 0; if it jumped forward more than N days, apply rules 1-6 as a stop | One place handles clock mistakes |

How "downtime" would be measured (for rules 1-6 and 11): the server already saves every 5 minutes; storing the time
of the last save (and of the clean shutdown, which the save-on-stop work added) gives "stopped at" and "started at".
One shared helper then shifts the timers above at start.

Open questions for the owner:

1. Is the principle right (paused for costs, capped for rewards)?
2. Rule 4: should harvesters earn during downtime at all, and how many hours?
3. Rule 6: veteran rewards by days the server ran, or by days you actually logged in?
4. Anything that *should* advance while the server is off (businesses later, goal 5)?

## Owner's answers (2026-12-10)

1. **Principle: yes.** A stopped server is paused time for anything that costs you; rewards are capped. So rules 1,
   2, 3, 5 and 8 (listing age) stand as written above. Rules 9 (save the Jawa rotation) and 11 (clock guard) were
   approved separately the same day; the clock guard's "jumped forward" threshold is **7 days**.
2. **Harvesters and generators: cap downtime catch-up at 48 hours** (rule 4).
3. **Veteran rewards count days you logged in**, not calendar days or server days (rule 6). One step per day played.
4. **Businesses (goal 5), once they earn: capped like harvesters** (48 h of downtime production, upkeep frozen).

Since the draft: the simulated bazaar's daily caps are now saved across restarts (live 2026-12-10, goal 16), so
rule 8 only needs the listing-age part.

## Implementation status

- Rules 1, 5 and 11 built 2026-12-12 (not deployed): `MMOCoreORB/src/server/zone/managers/offline/DowntimeClock`
  stores "last seen running" (every minute) and the total stopped time in its own database, `solo_clock`. Each
  structure keeps how much of that total it has absorbed and moves `lastMaintenanceTime` forward by the rest before
  charging, so houses, harvesters, generators and factories pay nothing for a stop. Structures that existed before
  the change start counting from their first update after it (the deploy restart itself is still charged). Up to
  one minute per stop (between the last heartbeat and the stop) also goes uncharged. GM check: `/server downtime
  [oid]`. Tests: `DowntimeClockTest`, scenarios `offline/maintenance-before` and `-after`.
- Rules 2, 3, 4, 6, 8 and 9, and Codex's two clock fixes, built 2026-12-12 night (43f8b0ce35, not deployed). What
  each does and the deploy checklist: `docs/reviews/claude-fixes-2026-12-12.md`. Rules 7 and 10 need nothing.
- **All of the above live 2026-12-13 06:46** (owner OK). 2026-12-13 later: powered harvester tested across a fake
  72 h stop, and two fixes (hopper cap on the GM read-out, no reset without the clock database), commit 9cf9b2a8d1,
  **not deployed**. See `docs/reviews/claude-fixes-2026-12-12.md`.
