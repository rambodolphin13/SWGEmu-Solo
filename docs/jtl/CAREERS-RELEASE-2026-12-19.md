# Space career release · December 19, 2026

The live Solo server loaded the five career changes at 05:54 ET. The release kept the existing SWG-150 and SWG-151 fixes. A leased tester checked launch, station menus and landing on live. Jobs with payouts, ship refits and restart experiments were confined to private restores. All times below are Eastern.

## Release and recovery

The five inputs matched the corresponding Git blobs at Solo `479225f91d`. The installed files and running executable were checked separately.

| File in MMOCoreORB | Last change | SHA-256 prefix |
| --- | --- | --- |
| `src/server/zone/managers/director/DirectorManager.cpp` | `5373bd153a` | `84a38a164639` |
| `src/server/zone/managers/director/DirectorManager.h` | `5373bd153a` | `92930c7b5f91` |
| `src/server/zone/objects/scene/LuaSceneObject.cpp` | `db07573945` | `11857e3535df` |
| `bin/scripts/screenplays/space/spacestations/StationJobs.lua` | `18724db859` | `9581c22a6aad` |
| `bin/scripts/screenplays/space/spacestations/StationTrades.lua` | `5373bd153a` | `57ea4ba86009` |

The first backup at 05:26 preceded a separate business and events release. After that release, preflight used fresh restores of `20261219-052855-post-swg150`. All 17 scenarios in the DevKit regression list passed across the restores with 276 required matches. The passes came from separate runs. Failed attempts included a missing client step result, occupied placement sites and incompatible test clients for trading or crafting. Isolating the runs and using the appropriate clients resolved the checks. SWG-161 and SWG-162 track the shared harness and placement issues.

With no connected players, the DevKit stopped the server cleanly after the hot backup `20261219-055115-hot-pre-career-live`. The master transaction and database save completed. The stopped backup below is the recovery point immediately before the sync. The live database was never replaced.

| Snapshot | Checks |
| --- | --- |
| `20261219-055249-stopped-pre-career-live` | 34/34 databases. Booted two private copies with the release binary. |
| `20261219-060020-post-space-careers` | 34/34 databases after the first scheduled save. A separate restore booted and ran cargo tests. |

Both snapshots are under `/opt/swgemu-backups/` and `D:\SWGBackups\`. All 50 files per snapshot on each drive matched the sizes and SHA-256 digests in the manifests. Both rosters contained the same 12 characters, with zero dirty character records. The supply ledger kept its identity, the terms log matched byte for byte and the sequence advanced from 15 to 16 for startup.

The matching recovery code is under `/opt/swgemu-solo/backups/devkit/`. Verified the previous executable at `20261219-pre-space-careers-b490fc9d37e0/core3` and checked the three C++ files in `20261219-055311` and both Lua files in `20261219-055313` against their pre-sync hashes. A save restore would discard later player progress. Keep the recovery files together.

## Live checks

The guarded DevKit build took 66 seconds with Clang 19. Core3 started at 05:54:21 and reported ready in 23 seconds. The installed executable and the running process both had SHA-256 `776a1b1e67d463eb556790e09d4a785915cd1444bdebdd04776969080f89001d`. The comparison covered 4,300 other source files, 35,905 other scripts and nine configuration files. All 40,214 digests matched. The comparison excludes symlinks, the engine-written resource spawn file and build-generated revision text. No TRE or client installation changed.

- `tester/ready` matched 3/3. `jtl/station-menu-roundtrip` matched 15/15. The tester launched an existing Z-95, flew to the Tatooine station, checked the bounty and veteran lock, convoy status and four trade quotes, returned to dispatch and landed at Mos Eisley. The tester used a position command to return to the original starport cell after landing.
- The pre-restart export at 05:31, the export after landing at 05:56 and a fresh login at 06:08 agreed on cash, bank balance, all 54 object IDs including the character, 22 skills, pilot coordinates, ship condition and equipment. The later login also confirmed the saved parent cell and waypoints. The board wrote its normal last-offer key. Flight and session data such as ship orientation and timestamps changed. No live contract, payout or inventory grant was made.
- MariaDB remained on the local listener at port 3307. The supply contract guard and event runner were checked after startup. By 06:26, six scheduled saves had completed with committed master transactions.
- The warning comparison flagged seven lines. Older logs contain all seven, covering an interleaved nebula message, three appearance lookups and three unnamed auction templates. The dated engine log also repeated existing template, optional file and test-client status packet messages. No new error signature, station exception, Lua traceback, supply worker failure or database recovery error was found. The existing warnings remain visible.
- All 25 JTL Lua test files passed against the deployed scripts, including 18 station groups covering 240 cargo postings, 120 worksite paths and 60 combat routes. A separate test executable linked the live build objects with the test-only distance and repair units. All 24 native checks passed. Those tests ran outside the live process.

## Flights on copies of the release

All three restores used the same executable digest as the running process and matched both deployed scripts. Paid job checks used the DevKit station runner with tester privileges confined to staging and measurements. The pilot was vulnerable in flight. Amounts below exclude combat loot. The checks compare credits, inventory, claim removal and the paid counter when server diagnostics are available.

| Career | Required matches | Confirmed result |
| --- | ---: | --- |
| Asteroid mining | 34 | Interrupted and reacquired the iron asteroid. Two 12-second holds yielded one stack of 200 iron, with no cash. |
| Salvage | 31 | Interrupted and reacquired the wreck. Two 9-second holds yielded one Durasteel plating component, with no cash. |
| Veteran bounty | 40 | Two completed jobs unlocked the warrant. Destroying the named leader paid 3,150 credits. The wingman marker cleared. |
| Local bounty | 27 | The assigned kill paid 1,350 credits. The target marker cleared. |
| Convoy | 36 | Both freighters escaped. The first raider dropped off the list before the second appeared. Two survivors paid 2,160 credits. |
| Freight | 38 | Talus offered no unload option. Corellia accepted the shipment and paid 1,800 credits. |
| Smuggling | 38 | After a customs scan and escape, the 12-second covert transfer succeeded. The interceptor marker cleared. Paid 3,240 credits. |

All seven settlements passed 244 required checks. Each job incremented the completion count exactly once and left no outstanding payment. The five cash settlements totaled 11,700 credits across two private copies. Both temporary work sites reported their proper names, stopped progress on vertical departure and disappeared after completion. A separate freight cancellation passed 30 checks with no cash, item or completion credit.

One pilot inspected all ten civilian boards in order from Tatooine through Naboo, Corellia, Lok, Dantooine, Talus, Yavin IV, Rori, Dathomir and Endor. The tour passed 85 checks, with no resync on the 20 flight legs.

### Restart behavior

- **Completed job.** The pilot finished a Tatooine salvage contract and left the voucher unclaimed. Audits on each side of a controlled restart matched the wallet, component choice, 1,400 gross credits due and two previous collections. The pilot returned on the ground. After relaunch and travel to Naboo, the wallet increased by exactly 1,260 credits, the counter advanced to three and no payment or component remained. This sequence passed 48 checks.
- **Unfinished job.** At Naboo, accepting a mining contract changed the waypoint list from empty at revision 125 to one entry at 126. The board still showed 892 seconds remaining before the controlled stop. Stopping the sandbox disconnected the staging client as intended. On first reconnect, before moving, the list was empty at revision 127. The wallet and three completed jobs were intact, with no new reward. The pilot relaunched and saw new work. The reconnect passed 12 checks. The intentional disconnect of the staging session is recorded separately from the reconnect result.

### Ordinary pilot

A new non-admin character on Naboo joined the squadron, received the initial patrol and flew the trainer-issued prototype Z-95. The station showed zero and one of the two required jobs before salvage and mining. After both collections the veteran option appeared. The pilot then finished a local bounty, landed and returned to the trainer. The trainer still recognized the unfinished first patrol and the original ship control device remained in the inventory. The three station receipts totaled 4,050 credits. This pilot used no diagnostic, credit, equipment, skill or teleport commands. The six sessions passed 79 checks in total.

Together, the seven settlements, cancellation, ten-board tour, two restart cases and ordinary pilot accounted for **498 required matches across 20 passing reports**. This total excludes setup retries and the live, offline and preflight checks.

## Evidence and limits

All three release sandboxes and the temporary build directories were removed after validation. The local DevKit evidence is under `state/tests/` for December 19. Search by the following start times and scenario names. The earlier [sandbox report](CAREERS-CHECKS-2026-12-18.md) covers additional failure paths such as cargo seizure and ship loss. [Station dispatch](STATION-JOBS.md) lists flight rules and prices.

| Start | Scenario |
| --- | --- |
| 05:55:04 / 05:55:08 | Live `tester/ready` and `jtl/station-menu-roundtrip` |
| 05:55:45 | Native distance, repair, credit, ship agent and space zone tests |
| 05:56:45 / 05:57:37 | Cancelled freight and ten-board tour |
| 05:57:06 / 06:00:49 | Interrupted mining and salvage |
| 06:01:47 / 06:09:41 | Freight detour and customs escape |
| 06:05:52 / 06:09:20 / 06:11:30 | Veteran, local and convoy |
| 06:14:50 / 06:16:55 / 06:18:39 / 06:19:32 | Deferred salvage, two audits and relaunch for redemption |
| 06:15:49 through 06:25:42 | Ordinary player recruitment and station progression |
| 06:23:07 | Active mining interruption and first reconnect |

In the private landing setup, normal landing succeeded but two attempts to return the tester to the indoor starting point timed out. The first lacked tester privileges. The next sent a literal placeholder. Resolving the tester name for the setup command and turning privileges back off succeeded on the run started at 06:05:38. The live return had already passed. The initial redemption attempt expected to start in space and stopped on the ground before interacting with a board. The repeat used standard launch preparation before the same redemption checks.

The offline DevKit space suite passed 241 tests in Debian. Windows passed 221 and skipped 11. These results overlap. The connected pilots used automatic flight and aiming. The tests cover server messages, object state and credits. Graphical presentation, manual difficulty and abrupt power loss remain unverified.
