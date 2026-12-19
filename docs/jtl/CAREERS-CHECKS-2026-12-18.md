# Station career flight checks

Codex · December 18, 2026 ET · SWG-078, SWG-101–103, SWG-142–143, SWG-156–160

All seven dispatch careers reached a valid settlement on an isolated server. One pilot checked all ten civilian station boards on a single flight. [Station dispatch](STATION-JOBS.md) lists the objectives and current amounts. The first sandbox runs denied a qualifying kill, left a destroyed pirate on the mission list and sent generic object names for both work sites. Replays confirmed the corrections. The fixes remain in the local checkout. No part of this test deployed to the live server.

| Job | Verified outcome |
| --- | --- |
| Local bounty | 1,350 credits for the assigned kill, separate from combat loot. |
| Veteran bounty | 3,150 credits for the leader. The surviving wingman cleared. A prior ship loss paid nothing. |
| Convoy | 2,160 credits for both transports escaping. Offline checks also cover 1,080 for one survivor and zero for a lost convoy. |
| Freight | 1,800 credits after direct delivery. Wrong-sector travel and confirmed cancellation gave no reward. |
| Smuggling | 3,240 credits for a covert handoff, including one escape from customs. A completed scan seized the shipment without payment. |
| Salvage | 1,260 credits or one component. Tested plating, booster and capacitor independently. |
| Mining | 1,440 credits or one 200-unit stack of iron. |

Solo commits `db07573945` and `046a741c8e` cover kill credit, mission markers and the native distance regression. `5373bd153a` covers price calculation and work site names. `1791414734` checks the actual basic chassis and `18724db859` corrects countdown text.

DevKit `dced8fe`, `f8ea9c7` and `86c66f7` include the connected scenarios, the private client reader, the return to the trainer, regression tests and replay instructions in `scenarios/jtl/STATION-FLIGHT.md`. Use a named restore and a leased tester. The scenarios change the sandbox save and may disable the pilot's ship.

## Environment

All flights here used the isolated `codex-careers` restore of `20261218-200505-post-offline-dec4` in slot 8. All 34 database files passed the backup integrity check. The first flights used the restored server binary. Subsequent runs used a private Core3 with the Lua distance fix (SHA-256 `a3e9e1264e1cb64df756cc20d69a65f338ae7d29c7ed9645747d39ef5d914e20`). From 21:30 the sandbox used the final build with the named spawn helper (SHA-256 `218445f6312e422fe067509523a406a30d0622142dc995dd11d1d9bfedd66b42`). The private builds read the existing Linux build inputs and recompiled LuaSceneObject.cpp, then also DirectorManager.cpp. No deployment or graphical playtest was part of this verification.

Testcodex flew the named DevKit Z-95. Early launch preparation included repair funds on the disposable copy. The final runner skips that grant. At 21:11 the test fixture fitted a Vortex Mk3 reactor, Conservator QX2 capacitor and Boltdriver to this ship. The fixture used tester privileges for setup. God mode was off for flight and station choices. The pilot was vulnerable. The test client flew coordinates and aimed automatically.

The ordinary Testpcodex character flew a trainer-issued prototype Z-95. All eight attempts from 21:34 through 22:01 reported the same ship ID. A review of the submitted commands found only conversation, launch and hyperspace commands alongside the client's normal flight, targeting and shooting steps. Six jobs paid 11,250 credits in station receipts. The first convoy was abandoned and the veteran attempt ended in a disabled ship. The non-admin checks used receipts and reopened the board because this player had no diagnostic access to balances.

Credit checks compare cash plus bank immediately before and after collection, with combat loot already received before the first snapshot. The harness uses tester privileges for those snapshots. It checks the character export, paid count, outstanding voucher and a second visit to the board. The first mining run used a receipt and reconnect audit. The repeat measured both snapshots. These tests measure contract behaviour without establishing manual combat difficulty.

The saved settlement records were also checked together. They cover all seven gross rewards. Every measured cash choice paid the expected net amount without adding an item. Every measured material choice added one object without any station credits. The item template checks covered all three ship parts and a 200-unit mineral stack. Earlier attempts predate the structured settlement field and are described in the flight table.

Logs are under `DevKit/state/tests`. The times in the evidence tables are the local times in the run folder names. At handoff, both services were stopped, the test restore was removed, and the private build and client directories were removed. The graphical client and manual difficulty still need a playtest.

## What changed

- **Bounty credit (SWG-142).** At 20:25:13 the assigned Tier 1 leader was destroyed about 84 m from the pilot. The pilot earned 81 loot credits and 3,086 combat XP but was denied the warrant. A temporary ship can leave the zone before the delayed DESTROYEDSHIP event. The previous range check rejected the detached victim. StationJobs now requires the same marked leader, owner, valid original pilot, active contract and sector, then compares all three final coordinates. A victim in another sector is rejected. The boundary tests cover 2,500 and 2,501 m on both tiers.
- **Altitude (SWG-103).** LuaSceneObject now calls getDistanceTo3d for the three-axis function. A temporary diagnostic in the sandbox greeting returned 300 m vertically, 500 m on a 300-by-400 diagonal and 100 m horizontally on a 60-by-80 offset. The checkout contains no diagnostic. Dispatch keeps explicit XYZ distance to support older binaries.
- **Secondary contacts (SWG-143).** During the 20:35:34 convoy the second pirate arrived after the first died. The server's next list still included both attackers and both transports. Dispatch now unmarks lost secondary attackers on the next regular tick. This leaves the leader available for delayed credit, preserves living escorts and avoids clearing unrelated mission entries.
- **Test client (SWG-078).** Private clients lacked the Lua object library. The waypoint client can use a named sandbox's object library by link. With the link the repeated nil getTemplate errors stopped. It also records the mission list revision to order changes within a single update and accepts explicit checks for a particular object's removal.
- **Prices and interrupted jobs (SWG-156).** The postings duplicated their net amounts, and the claim display rounded the net while the actual wallet transfer rounded the fee. All seven prices now come from the dispatch tables, with convoy gross specified per survivor. The new test changes the gross to 2,001 and expects a 200 credit commission, a 1,801 credit offer and a 1,801 credit payment. At 1,206 gross per survivor, the single fee on the combined claim yields 1,086 for one and 2,171 for two. The board shows those exact totals when necessary. Current gameplay amounts are unchanged.
- **Work site names (SWG-157).** Both site models used `@obj_n:unknown_object`. Naming after spawning failed the connected name check. `spawnNamedSceneObject` sets the name before zone transfer sends the original object to nearby players. The existing `spawnSceneObject` signature and permanent scenery are unchanged. The new scripts retain the original unlabelled spawn path on older servers.
- **Recruitment (SWG-158).** V3-FX was silent on the first walk-up at 21:28:17. `ordinary_pilot.py recruit` succeeded at 21:29:19 on the same character. The runner now retries an unanswered greeting once and requires the original dialogue ID before making any selection.
- **Countdown (SWG-159).** A Dantooine hail showed “Dispatch will reopen in 1 seconds.” A test also reproduced the same wording as the convoy window closed. Solo `18724db859` uses singular or plural for the cooldown, job time left and both convoy countdowns. The regression checks the final two seconds and expiration.
- **Ship names (SWG-160).** The headless fire report showed Commerce Raider Leader for Tallis Renn. The private client now reads the server's custom name change for a tangible object and checks each name against the mission ship ID. The subsequent warrant flights received the expected names. No ship name change was required on the server.

The restart check used the tester's own character exports. The waypoint list before taking work was empty at update 177. Update 178 contained the temporary marker 281475003889877. The board still showed an active contract with 892 seconds left when the controlled stop was requested. First login after restart, before moving the player, showed an empty list at update 179, no claim and 12 paid jobs. The board issued fresh work. No additional login cleanup was needed. This covers a controlled server stop, without establishing the result after a crash or partial save.

## Regression coverage

All 25 Lua test files in `docs/jtl/tests` passed, each in a separate process. This includes crew stations, trainer progression, Ace retirement, repair pricing, escorts, duty missions and recovery.

The DevKit space test suite passed 241 of 241 tests under Debian. Windows passed 221 and skipped 11. These were separate runs of `python -B -m unittest discover -s tests -p "test_jtl*.py"`. The Windows environment lacks some of the platform and compiler checks available on Debian. The totals overlap and should be counted separately.

The offline station suite drives the registered handlers and templates with simulated game objects. Its 18 groups exercise all 10 boards, 20 route points, 240 cargo postings, 120 extraction runs and 60 combat routes. The cases include full inventories, retry, credit ceilings, double collection, cancelled or expired work, invalid pilots and ships, delayed events, wrong sectors, customs, one or zero survivors, simultaneous pilots at a site and station schedule changes. Tests check the three basic chassis against their object templates. All six cargo attempts require the hyperdrive warning, with local work immediately available. These counts are separate from connected flights.

Native test `LuaSceneObjectTest.AltitudeInPositionDistance` (Solo `046a741c8e`) failed on the pre-fix object file, returning 0 m instead of 300 m and 300 m instead of 500 m. The private build with the fixed binding passed. DevKit scratch report `20261218-211323-unit-bd8a8dfe` contains 24 passes covering the binding, space range and areas, ship agents, slot repairs and credit handling. This isolated test executable included the checkout's slot tests as well as the new regression. A fresh CMake configuration discovers the new test before building with COMPILE_TESTS enabled.

After the second restore, the unit executable included both modified server implementations. The 24 focused tests passed again in scratch report `20261218-225731-unit-97b703a0`. Its databases were isolated from the running sandbox. The unit executable was never installed as a server.

## Connected evidence

Across 52 station and ordinary-pilot sessions, 42 passed with 964 required matches. The ten failed reports remain in the history. They include the original bugs, early runner problems, a controlled disconnect and combat or escort losses. With the final game scripts there were 14 passes in 15 sessions. The failure was the detour parser before taking work. All 11 sessions from the corrected detour onward passed with 252 required matches. The final fresh pilot sequence accounts for six of these sessions and 77 matches.

Local start times are for December 18 unless otherwise noted. The same tester kept its ship and save through the private restarts. The temporary measurement was removed at 20:43. The later convoy fee wording and singular countdown were staged on the 22:09 restart. All fifteen station scripts then matched the checkout. There were no station errors or Lua tracebacks in the startup logs.

| Start ET | Station flight | Required checks | Result |
| --- | --- | ---: | --- |
| 20:17:52, 20:18:54 | Launch, disconnect on assignment, then mine | 8, 18 | Reopening showed cooldown. Two 12-second holds. Chose 200 units of iron. |
| 20:21:56 | Mining audit on reconnect | 5 | One stack, no outstanding payment and one settled job. |
| 20:22:12, 20:24:02 | Salvage, return to collect | First failed, then 16 | The first test reader filtered object removal. Reconnected to a valid claim and received one durasteel plating and zero credits. The second settled job unlocked veteran work. |
| 20:25:13 | Local warrant on the original build | Failed | Close-range kill received combat loot and experience but no station payment. Reproduced SWG-142. |
| 20:28:46 | Local warrant with distance check | 30 | Assigned leader destroyed, 1,350 credits exactly once. |
| 20:32:01 | Veteran bounty | Failed | The original flight stopped shooting with the leader still alive. The rerun used a longer firing window. |
| 20:35:34 | Convoy | 29 | Both escaped and paid 2,160 credits. Reviewing the complete marker sequence exposed SWG-143. |
| 20:40:22 | Interrupt salvage, leave voucher open | 15 | Broke contact by 275 m in altitude. Reacquired both timed work faces and checked removal of this wreck by ID. The saved offer was a Gallofree booster or cash. |
| 20:44:14 | Launch and collect after a full server stop and start | 19 | Cash rose from 2,013,510 to 2,014,770. The job count went from four to five. No component or second claim. |
| 20:45:00 | Convoy after SWG-143 | 28 | Two confirmed kills, two survivors and 2,160 credits. By server revision, the list sizes were 1, 2, 3, 2, 3, 2, 1, 0. The raiders cleared 893 and 2,066 ms after destruction. |
| 20:48:45, 20:52:47 | Veteran loss and audit | Loss, then 5 | The Z-95 lost its weapon and reactor. Dispatch terminated the job and removed both contacts. No claim, material or change in wallet or paid count. |
| 20:53:18 | Freight from Tatooine to Naboo | 34 | No unload at origin. The marker kept its name, position and sector across refresh and hyperspace. Unloaded at Naboo and collected 1,800 credits once. |
| 20:56:51 | Cancel freight at Naboo | 28 | Kept the assignment once, then confirmed release. Cooldown, unchanged wallet and paid count, no new object or remaining claim. |
| 20:57:57 | Smuggling from Naboo to Tatooine | 37 | Escaped customs after six seconds, survived the interceptor and held for 12,002 ms. The contact cleared and the job paid 3,240 credits once. |
| 21:03:19 | Customs seizure at Naboo | 25 | Seized after 15,001 ms. Interceptor list went from one to zero. Unchanged balance and paid count, no item and no voucher. |
| 21:06:47 | Wrong freight sector | 23 | Accepted at Naboo for Tatooine and jumped to Corellia. The contract ended with no credit, item, paid-count increment or open claim. |
| 21:08:32 | Corellia salvage | 29 | Holds lasted 9,000 and 9,001 ms. One Gallofree light booster (template CRC 3464833334), zero cash. |
| 21:11:17 | Upgraded veteran flight | 40 | Destroyed the assigned leader with the wingman alive. The four mission lists held 1, 2, 1 and 0 ships. Combat loot was 267. The separate station voucher paid 3,150 once on a gross award of 3,500. |
| 21:14:31 | Tatooine salvage | 28 | One CAP1 capacitor (template CRC 2199112004), no credits. Together with plating and the booster this exercises all three component choices. |
| 21:16:58 | Interrupt mining | 31 | Vertical move broke contact. Two completed holds, scenery removed by ID. Collected a second distinct stack of 200 iron. No cash. |
| 21:20:47, 21:23:52 | Restart during an active job, first login audit | Expected disconnect, then 5 | Nineteen checks matched while connected. The stop ended the client, so its report is a failure. The follow-up found no open claim or stale flight marker. |
| 21:24:17 | Test of post-spawn asteroid rename | Failed | The pilot reached the seam, but the baseline still carried the fallback name. Replaced the post-spawn rename with the named spawn helper. |
| 21:28:17, 21:29:19 | First ordinary pilot recruitment | Failed, then 7 | First walk-up had no trainer reply. The same pilot reconnected and joined through the trainer. The final runner checks the reply before retrying. |
| 21:31:08 | Mine and sell on the second private build | 31 | Client found Iron asteroid on approach. Both holds completed. Received 1,440 credits with no additional stack. |
| 21:34:34 | Ordinary pilot salvage at Naboo | 22 | Recruiter-issued prototype Z-95. Patrol waypoint and dispatch marker observed. Veteran work locked at 0/2. Found Salvage wreck by name and ID. A 1,260 credit receipt followed the 140 credit commission. |
| 21:37:42 | Ordinary pilot mining at Naboo | 22 | Veteran work locked at 1/2. Found Iron asteroid by name and ID. Holds of 12,001 ms each. Received 1,440 credits after the 160 credit fee. |
| 21:41:05 | Ordinary pilot local bounty at Naboo | 19 | Veteran work available after two jobs. Kessa Thorn destroyed. Ship marker count fell from one to zero. Separate 134 credit loot, 2,947 combat XP and 1,350 credit station receipt. |
| 21:43:39 | Ordinary pilot freight from Naboo to Lok | 23 | Kept the issued prototype through hyperspace. Freight accepted at Lok, 1,800 credit receipt. Another hail showed the cooldown. |
| 21:46:23 | Ordinary pilot smuggling from Lok to Dantooine | 27 | Avoided the customs perimeter. Received the interceptor contact, held for 12 seconds and cleared the contact. Paid 3,240 credits after the 360 credit fee. |
| 21:51:07 | Ordinary pilot convoy at Dantooine | Failed | First raider destroyed. The pilot held position beside a stalled second pirate as both freighters reached the exit. The range warning at 163,908 ms preceded abandonment at 193,910 ms. All mission ships cleared by revision 12. Changed the runner to break off and escort after a stalled or prolonged pursuit. |
| 21:55:23 | Retry ordinary convoy at Dantooine | 22 | Waited through the closed window. The next call changed to reactor coils and reversed the route. Both transports escaped. The ship list went 1, 2, 3, 2, 3, 2, 1, 0. Paid 2,160 after 240 in fees. Reopening reproduced the singular countdown error. |
| 22:01:43 | Ordinary veteran attempt at Dantooine | Failed | The prototype hit the named leader, but the pilot's own reactor went down at 341,288 ms, before a credited kill. At 341,611 ms dispatch ended the contract and removed both targets. No station receipt. This run exposed a separate test client naming gap. |
| 22:10:16 | Local bounty with the final scripts | 30 | The pilot received a rename at 70,459 ms matching Nima Voss to the mission ship. Leader destroyed. Paid count 13 to 14. Net 1,350 and no extra item. |
| 22:12:52 | Veteran replay with ship labels | 28 | Matched Daro Kett and the wingman to their assigned IDs. The leader alone earned 3,150 station credits. Paid count 14 to 15, zero extra items. |
| 22:15:19 | Convoy with ship labels | 28 | Matched Wayfarer One, Wayfarer Two and each Cargo raider to a distinct ID. Both freighters escaped. Paid 2,160. Paid count 15 to 16. Final list empty. |
| 22:19:07 | First detour command | Failed | The runner treated the word detour as a tour command. It failed before accepting freight. DevKit f8ea9c7 separates the two operations and adds a regression. |
| 22:19:32 | Tatooine freight to Naboo via Rori | 35 | No unload at origin or Rori. Both replot checks kept the same location. The ship crossed 12,365 m from Rori to Naboo. Only Naboo offered unloading. Paid count 16 to 17, 1,800 credits once. |
| 22:26:50 | Covert transfer from Naboo to Lok | 36 | No scan. Cargo interceptor matched its mission ID, then cleared. Hold 12,001 ms. Net 3,240, paid count 17 to 18. |
| 22:31:24 | Lok salvage with payment deferred | 12 | Found Salvage wreck by name. Holds of 9,001 ms each, confirmed removal by object ID. Recovered durasteel plating and left the offer unclaimed. |
| 22:33:32 | Reconnect in Lok and redeem at Tatooine | 23 | The stored 1,400 gross voucher, material code 1, paid count, balance and inventory survived hyperspace unchanged. Tatooine delivered one plating with template CRC 3166077841, zero cash and one new completion. Reopening offered no second claim. |
| 22:36:02 | All ten civilian boards | 69 | 1,098.9 seconds. Nine hyperspace jumps in the same ship. Visited Tatooine, Naboo, Corellia, Lok, Dantooine, Talus, Yavin IV, Rori, Dathomir and Endor. Checked the combat menu, convoy quote or next signal, all four trade prices and the return to dispatch on each board. |
| 22:56:22 | Fresh ordinary player joins Vortex | 7 | New character after a fresh restore at 22:55:33. V3-FX answered on the first hail and the optional retry was skipped. Novice Rebel pilot skill, original patrol quest and prototype Z-95 verified. |
| 22:56:58 | Fresh ordinary salvage | 22 | The trainer patrol marker was present on takeoff. The station board started at 0/2. Salvage paid 1,260 credits and the next hail showed cooldown. |
| 23:00:17 | Fresh ordinary mining | 20 | Veteran work locked at 1/2. Found Iron asteroid by name. Holds of 12,001 and 12,002 ms. Correct scenery removed. Paid 1,440 credits. |
| 23:03:25 | Fresh ordinary local bounty | 19 | Veteran work offered after the second payment. Transponder and ship name both identified Nima Voss. Destroyed leader, empty marker list, 1,350 credit receipt. |
| 23:05:59 | Naboo landing | 7 | Used the unmodified landing choices with the job board present. Returned to the ground with zero approach resyncs. |
| 23:06:15 | Silent hail on return to V3-FX | 2 | Withheld the initial request to exercise the timeout. The client sent one conditional hail, made no selections and received the first-patrol-active response `s_e6a9899d`. The original prototype control device was still present. |
