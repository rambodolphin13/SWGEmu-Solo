# JTL flight checks, December 15, 2026

Codex tested private restores of `20261215-090003-auto` with the v3 headless client. The day began on Solo `00aa11bc08` and DevKit `f4475ef`. All times below are local run starts. DevKit keeps the evidence in `state/tests/20261215-*` and the sandbox lifecycle in `state/actions.jsonl`.

## Release at 20:43 ET

Solo `c560aa2e66` shipped 12 server source files and 39 Lua files. Core3 reached READY after the rebuild. DevKit `55eb56f` records the flight scenarios and checks. The sandbox results below remain separate from the live startup check. The headless client changes remain in source. No client installation, NGE edits or changes to the saved pilot were made.

- Pilot progression includes squadron conversations, Tier 4 and retirement fixes, duty spawns, Yavin escort cleanup and prisoner recovery.
- Space combat now uses the configured AI damage range, applies remaining armor plate health, reports the damaged component and suppresses duplicate losses. Kessel cleanup follows the active encounter. Star Ravager ship values stayed unchanged pending manual aim and earned-equipment comparisons.
- Travel covers station landing destinations, disabled-ship movement and jumps, repair access, and ship storage on reconnect.
- [Station dispatch](STATION-JOBS.md) adds bounties, timed convoy calls, freight, smuggling, wreck salvage and asteroid mining at ten civilian stations.

## Current checkpoint

| Question | Result |
| --- | --- |
| Where can the earned pilot resume? | Mining Outpost, Dantooine. The original prototype is stored. Procedures II learned. `inspect/vortex_mission_4` accepted once. Keep `codex-pilot15` stopped in slot 6. |
| Did the prisoners get out? | Yes. The ordinary pilot received one 5,000-credit payment. A disabled movement bug affected that win. On the corrected build a separate vulnerable starter passed 12/12, arrived under power 761.4 m from the transport and observed 316.970 seconds without late rewards. |
| What changed for a disabled pilot? | The server now holds position and blocks a jump through transfer. On the corrected build the same disabled ship launched 599.97 m from Dantooine station. The pilot paid 100 credits for repairs and flew to Lok. |
| Can a solo pilot leave Kessel after winning? | Six verified extractions. The first four also passed a restart and relaunch. The Light and Vortex returns landed at Mos Eisley and launched again. All used a staged X-wing, normal damage and assisted aim. |
| What matters most on withdrawal? | On the reference fit, two returns without departure IFF took 21 and 14 countdown hits. The two with it took zero. The four flights used the same moving withdrawal. |
| Did the old reward issue recur? | The separate scientist escort replay observed two actual disabled-ship timers expire after the mission ended. No extra XP or credits arrived. A disabled TIE on the later prisoner mission paid 124 credits while the mission was still active. |

No ship values changed. The useful next progression check is the assigned inspection. Manual aiming and equipment earned through a normal campaign remain open. Results below are chronological, including earlier failures that led to fixes.

## Earned progression · SWG-058 and SWG-062

Only the ordinary account logged into `codex-pilot15`. The pilot started in Moenia, used V3-FX, flew the issued prototype Z-95 and returned through Naboo station. No progression, items, credits or protection were granted by a tester. The harness uses coordinates, automatic aiming and the static starport terminal ID from the game snapshot. It launches from the exterior and does not test walking through the port.

| Run | Result | Evidence |
| --- | --- | --- |
| 09:34:26 recruit | 7 matches | V3-FX issued novice Rebel pilot, a starter and the patrol. |
| 09:36:18 patrol | 8 matches | Same starter after login, two patrol points, three TIEs, 2,402 XP and 257 loot credits. |
| 09:45:07 land | 7/7 | Reconnected in space, selected Naboo by station name and returned to Moenia. Rori uses the same model. |
| 09:45:18 report | 5/5 | 100 credits, 25 Rebel standing and the next assignment. |
| 09:45:53 hunt | 25/25 | Four ambient TIEs, all mission counters, journal win and landing. 3,188 XP, 332 loot credits, 20.3% chassis remaining. |
| 09:52:48 collect | 3/3 | After logout the trainer paid 200 credits and 50 Rebel standing. |
| 09:53:55 quote | 4/5 | Stock station quoted 502 credits for a quarter repair. The pilot declined. |
| 09:56:49 repair | 13/13 | After the script update and server restart the same ship received the 100-credit full quote, repair confirmation and a landing. |
| 10:01:57 briefing | 5/5 | No duplicate 200-credit reward. Third patrol entered the journal. |
| 10:05:29 escort | 10 matches, 1 failure | Two patrol points, rendezvous, five attacks stopped, freighter arrival and journal win. 3,937 XP and 380 loot credits. One correction on approach stopped the test before landing. |
| 10:21:07 land | 7/7 | Same Z-95 was at the station on relog. Returned to Moenia. |
| 10:21:27 escort-report | 6/6 | 500 credits, Fighter Flightsuit and 50 Rebel standing. |
| 10:22:11 veteran-briefing | 5/5 | No duplicate 500-credit reward. Fourth assignment entered the journal. |
| 10:22:19 veteran | 12 matches, 1 failure | Veteran commander and four escorts destroyed. Both objectives and journal win confirmed. One correction on the 8,812 m return leg stopped the old check. |
| 10:29:10 land | 7/7 | Reconnected at the correct station and landed. The updated approach assertion ran after the ground scene. |
| 10:29:21 veteran-report | 6/6 | 1,000 credits, 75 Rebel standing, Incom Ultralight Armor Plating, four training choices and the free starships skill. |
| 10:29:52 components | 7/7 | On relog, starships disappeared from the menu. No repeated payout. Earned XP qualified the pilot for component training and the game confirmed the skill grant. |
| 10:30:01 duty-menu | 4/4 | On relog, destroy and escort duty available without repeat payout. |
| 10:32:23 duty-menu | 4/4 | Same pilot after stopping and starting the server. Both duty options survived and the 1,000-credit reward did not repeat. |

Across four assignments the pilot destroyed 17 fighters, reached the 10,000 XP cap before training and received 1,800 mission credits plus 1,374 loot credits. The first two lessons were starships and components. The follow-up flights below cover duty, both remaining skills and the referral. The hunt left 20% chassis but the entire fourth assignment recorded only one incoming shield hit. Automated targeting and this small sample limit balance conclusions.

The first two successful runs use `proof.json` and the player step log. Later runs use `report.json` and `events.jsonl`. The first patrol and landing ran separately. The current harness combines them. Early attempts exposed a trainer elevation mismatch, a static terminal lookup failure and the ambiguous station model. One correction occurred during the first sortie and two during the hunt.

In `spacestation.lua` a reversed string search classified ships by display name. Starter pricing now uses the hull template. `tests/station-prices.lua` covers 24 partial and full quotes, cash limits, renamed ships, undamaged ships and ordinary pricing. The connected check confirmed repair through dialogue and the resulting menu. It did not independently measure the wallet delta.

### Approach quality · SWG-063

The third sortie had 72 position corrections. The five automated pursuits accounted for 60. Each of the other 12 occurred within 234 ms of starting a flight segment, including one at 221 ms on the final 4,845 m approach. The three long outbound legs recorded none. The harness now attempts dialogue and landing before evaluating the same zero-correction requirement for the return leg. That change preserves the failure and the landing result independently. The original log predates this change. Compare with manual flight before attributing these corrections to the server.

## Trainer and Ace coverage · SWG-059 and SWG-060

* Restored missing CorSec replies for Rhea and Rikkh. Recruitment and initial reward cases improved from 18/20 to 20/20. All 1,830 static links resolved.
* Repaired Turoldine's lesson choices after mission three and separated active duty from completion. CorSec and Inquisition now wait for the last Tier 4 mission report before promotion. All 12 Tier 4 cases now pass.
* Repaired RSF, CorSec and Black Epsilon retirement cleanup. Both admirals check eligibility before acting on Kessel journals. Ten simulated Ace routes passed repeat claim, surrender, retention and re-enlistment checks.
* In `codex-trainers15`, the three staged mastery runs passed 170 required checks. CorSec via Declann passed 57, Inquisition passed 59 and CorSec via Burke passed 54. The same CorSec pilot received a first badge, then an existing-badge response after a full server restart. Each staged career paid 25,000 credits once.

These tests staged skills and Kessel results. Native surrender through the full game, recovery of existing prematurely promoted saves and ordinary campaigns through Ace remain open. The offline suite includes journal checks for 114 story and 66 duty entries.

## Vulnerable combat · SWG-004 and SWG-061

On `codex-combat15`, the ordinary Smuggler pilot used staged ground travel. The Scyk survived three Black Sun fighters, earned 2,570 XP and 204 loot credits, and reached 52% armor. The relaunch and post-logout receipt runs passed 8/8 and 7/7. Dravis paid 100 credits and issued the next mission.

Star Ravager trials used staged prerequisites and ships with invulnerability off. The Z-95 was lost 1.603 seconds after the first shield hit before it could return fire. One X-wing pass missed contact at 1,526 m. After a 12,774-credit repair the same X-wing fired from 435.1 m. It had already taken damage on approach and was destroyed 3.637 seconds after opening fire, 58.948 seconds after first damage. No damage to the Corvette was recorded before the loss. Discard late client fire summaries. No solo victory or balance conclusion follows from these runs. No combat stats changed.

Repeated jumps after the loss exposed a silent refusal. `HyperspaceCommand.h` now tells a pilot with a destroyed chassis to repair before scheduling a jump. A private build passed 4/4 checks for the explanation and absent countdown, then 5/5 for paid repair, countdown and arrival in Kessel in the same ship. Private binary SHA-256 `841e68e3c36a1d8f0baaa36720efd0c760a73b0b7f381be9ee7d28903cd068f1`.

## YT-1300 crew · SWG-005

In `codex-crew15` a staged pilot and ordinary passenger passed 242 required assertions plus one setup check across eight successful paired runs.

| Scenario | Required | What the clients observed |
| --- | ---: | --- |
| crew-yt1300 | 19 | Paired boarding and landing |
| crew-gunner | 35 | Gunner seat and return |
| crew-return | 35 | Reseating on a second flight |
| crew-jump | 35 | Kessel round trip, turret outbound and room on return |
| crew-ports | 51 | Two Tatooine station dialogue landings and relaunch in the same ship |
| crew-disconnect | 19 | Saved the ship for a full logout |
| crew-reconnect | 24 | Relaunch and reseating after 206 seconds offline |
| crew-gunner-credit | 24 | Gunner alone destroyed a staged fighter, both clients received 330 base XP |

The test harness now distinguishes stations by name and tolerates coordinate rounding. Equipment, interior placement, the XP target and some landings were staged. No crew server change was needed. Walking into the turret and mouse aiming in the graphical client remain open.

## Follow-up flights from 10:44 · SWG-058, SWG-063 and SWG-067

The same ordinary character resumed on `codex-pilot15`. The 10:46:16 practice run passed 15/15 required checks on the earlier Naboo patrol route. Six ambient fighters yielded 4,709 XP and 452 loot credits. The 6,080 m approach to the station recorded zero corrections. This check now runs after landing and measures only the final approach.

Vortex destroy duty chooses an initial marker 12.5–17.5 km from launch. The sampler can exhaust all 100 draws even when part of that shell is inside the sector. The old callback indexed a missing result. The updated `SpaceDutyDestroyScreenplay.lua` uses a point toward the farthest corner within the permitted distance when that happens. It ends duty cleanly if no point fits or creation fails. Seven offline cases include forced exhaustion, normal random selection and cleanup. The shared sampler can still log the initial failed search. Only the duty script was added to this pilot's prior station fix.

The duty client reads the active waypoint sent to the player. An early attempt with that client missed V3-FX's name. The standard v3 client handled signup and lessons. No changes to the pilot's journal, ship, skills or inventory were made outside gameplay.

| Start | Result |
| --- | --- |
| 10:58:52 and 10:59:07 | Signup 5/5. Followed the 14,321 m marker. Two waves cleared, then lost the ship in the ambush. Three kills, 2,344 XP, 246 loot credits. Updated the runner for two kills in one burst. |
| 11:05:18 and 11:05:56 | Learned Procedures 1 (5/5). Confirmed a 100-credit repair and landed. One approach correction failed the final check. |
| 11:07:11 and 11:07:48 | Signup 5/5. Flew 12,957 m and 1,856 m to consecutive duty markers. Used earned IFF scramble for 15 seconds. Six kills paid 600 credits. Three more in round two before the final ambush stalled. 28 checks passed, one failed. Total nine kills, 7,133 XP and 830 loot credits. |
| 11:15:06 | The pilot started the return at 37% chassis and was destroyed before reaching the station. Naboo ground scene and duty abandonment recorded. |
| 11:18:31 and 11:19:18 | Learned Droid Interface 1 (5/5). On reconnect V3-FX gave the Vrovel referral (2/2). Four Tier 1 skills earned. |
| 11:19:32 | Confirmed another 100-credit repair. Landing succeeded, final approach logged one correction. |

## Dantooine transfer · SWG-069

At 11:20:35 the pilot jumped from Naboo to Dantooine. The 5,863 m approach had zero position corrections. Station clearance for Mining Outpost led back to Moenia at (4731, -4677). Both fighter and POB disembarkation read the ship's launch point. The Lua station binding now sets that point to the selected destination under the ship lock before scheduling storage. Only `LuaShipObject.cpp` changed in the private comparison build, SHA-256 `a681046cb4d3f5fba9c9f29a67c3b58fe5b9ed2685af52a7761c9952a21fd1fc`. The test checks both the planet and the outpost coordinates.

| Start | Ordinary transfer on the station fix |
| --- | --- |
| 11:27:20 | After restart the same prototype Z-95 flew the 5,808 m station approach with zero corrections. Mining Outpost arrival confirmed on Dantooine at (-640, 2505). 11/11. |
| 11:29:58 | Called the starter, flew 6,879 m in atmosphere and landed at the old Rebel base with zero corrections. The pilot earned the exploration badge. 5/5. |
| 11:32:08 | Walked through two rooms with the private room client. Vrovel granted the Tier 2 Lok escort (`escort/vortex_mission_1`). He recognized the active mission on a second conversation with no duplicate grant. Walked back outside. 7/7. |
| 11:33:05 | Flew the same starter 6,878 m back to Mining Outpost and confirmed the landing within one metre per axis. Zero corrections. 5/5. |

The station change still needs a cross-planet check with multiple crew members.

## Tier 2 on Lok · SWG-058, SWG-063 and SWG-070

After the restart the same pilot and original Z-95 resumed from Mining Outpost. Normal launch used terminal 3975463 from outside the building. The 5,195 m rendezvous approach and 3,106 m flight to the inspection site had zero corrections. Pursuit is less reliable. The raw log contains 244 ship position updates of type `shipsync` on the first flight and 28 on the reconnect. These include chasing during fire, which the individual flight summaries omit.

| Start | Result on codex-pilot15 |
| --- | --- |
| 11:48:01 | `ordinary-lok` passed nine checks then failed its final win check. Five attack alerts, Finn reached the end, the journal marked the escort won. Inspected the scientist's shuttle without docking, confirmed the inspection win and triggered three TIEs. Two destroyed for 6,511 XP. |
| 11:57:42 | `ordinary-lok-ambush` 2/2. Same launch and mission after reconnect. The remaining ship ID matched the original wave. The last kill earned 2,954 XP and the journal marked the ambush won. Total 9,465 combat XP across both runs. |
| 11:58:35 | `ordinary-lok-return` 10/10. The 5,779 m station approach had zero corrections. Confirmed arrival at Mining Outpost. |
| 12:01:07 | `ordinary-travel-base` 5/5. Flew 6,879 m to the old Rebel base. |
| 12:03:18 | `ordinary-lok-report-duty` 10/10. Vrovel gave the escort receipt and 5,000 credits, no repeat payment on reopening. Accepted destroy duty `vortex_mission_6` in Lok. |
| 12:04:21 | `ordinary-travel-mining` 5/5. Flew 6,878 m back to Mining Outpost. |
| 12:06:32 | `ordinary-lok-duty` passed 19 checks, then failed on the first fighter of wave three. Dantooine confirmed a full repair for 100 credits. Flew 13,786 m to the active Lok marker without corrections. Cleared the first two waves, three kills for 9,303 XP and 329 loot credits. No round payout. |
| 12:15:09 | `ordinary-lok-return` 10/10. The jump ended duty. The 5,847 m approach had zero corrections. Landed at Mining Outpost. |
| 12:17:42 | `ordinary-lok-repair` passed 14 checks, including the 100-credit full repair and Mining Outpost arrival. One correction on the final 567 m approach failed the strict flight check. |

SWG-070 affected the harness. The first alert selected a Rebel Z-95 that shared the Corsair Sloop model. The updated version checks names and limits each pursuit burst to 378 m. A 125-shot burst failed to destroy the second TIE and the last burst reacquired it. The revised route requires destruction events and the journal win. The full revised sequence has offline coverage. The actual win required the reconnect above.

The last duty wave arrived while IFF was recharging. The Z-95 lost seven components and fell to 38% chassis. All 400 client fire requests during that pursuit produced zero observed damage to the selected target. The pilot sandbox predates SWG-071 so the individual lost slots are unknown. The revised runner saves IFF for wave three and stops after two consecutive 40-shot bursts without damage to the selected ship or a chassis hit below 50%. Offline checks cover this change. A repeat round remains open.

`docs/jtl/tests/vortex-tier-two.lua` exercises the trainer handler with simulated outcomes and XP. It checks retries at all three stages, all four assignments, single payouts, the 59,999/60,000 training threshold, skill requirements and Tier 3 referral. The second story mission requires a Tier 2 lesson. Only the first story assignment has been completed by this ordinary pilot.

## Matched Star Ravager trials · SWG-004, SWG-064–066 and SWG-068

In `codex-ravager15` the 10:45:35 prerequisite setup passed 46/46 and the 10:47:32 refit passed 7/7. The assignment, X-wing and seven parts were staged. The pilot reinstalled the parts with ordinary compatibility and mass checks. Acquisition through play remains unverified. The route approached above the patrol, then closed during a burst from outside the equipped component's 512 m range. The client aimed at center. Neither trial proved a hit on a Corvette component.

| Run | First shield change | Opening range | First damage to loss | Opening to loss | Result |
| --- | --- | ---: | ---: | ---: | --- |
| 10:48:25 stock | 100% to 75.8% | 622.9 m | 8.803 s | 3.506 s | 7/8, no component damage |
| 10:54:09 updated | 100% to 78.4% | 624.5 m | 9.206 s | 4.412 s | 7/8, no component damage |

One comparison cannot separate normal variation from the effect of these three global fixes. No ship statistics or mission difficulty settings changed.

* SWG-064 · AI ships now use the configured damage minimum. Previously the maximum was used for both bounds. The scan of stock ship definitions found 662 ranged and 43 fixed entries.
* SWG-065 · When a plate's armor pool reaches zero, subsequent hits now consume its remaining hit points before damage reaches the interior. The original front plate passed through a hit of 45 while retaining 60 health in the isolated test.
* SWG-066 · AI turrets now forward the requested component. The projectile's byte value 255 decodes as the hull. Previously the turret passed reactor slot zero for every selection.
* SWG-068 · The second trial emitted four destruction events for the same X-wing in one millisecond. A subsequent build checks chassis health under the target lock before resolving a hit. The isolated test covers several hits at zero health and a second loss after repair.

The first private comparison binary had SHA-256 `1d732b63772d08d501b14ff7573f1d3a1f5bc23240e652f024dcd116576ab8fe`. The subsequent build is `2d1d4a724543511303ed31df936fa7fedbecd9326a4b78d0ecc77e6412e65126`. Both were linked from the same private tree with just the two changed space combat units recompiled.

### Assisted aim and withdrawal

These flights used the same refit. The private client led the shield generator using the moving ship's orientation and fired from the X-wing. The pilot used Rebel IFF scramble. No target shots were logged during its 15-second effect. Aimed attempts count client requests. A component damage event proves a health decrease on the named Corvette, without establishing which hardpoint was hit.

| Start | Range | In-range attempts | Component damage events | Pilot outcome |
| --- | ---: | ---: | ---: | --- |
| 11:00:03 | 415.6 m | 28 | 6 | Lost 10.845 s after opening, two destruction messages. 10/10 contact checks. |
| 11:09:59 | 423.3 m | 31 | 6 | Lost after 12.031 s with one destruction message after SWG-068. 10/10 contact checks. |
| 11:19:56 | 423.1 m | 6 | 5 | Returned 1,251 m above the encounter and remained aboard after six more seconds. 11/11 checks. |

The withdrawal took 19 incoming damage events and the lowest reported armor fraction was 5.4%. One approach correction, none on withdrawal. The first damage arrived 1.138 s before IFF activated. A short pass is feasible in this setup. Repeated passes, sustained solo victory and an earned loadout remain unverified. No Corvette kill, mission payout or XP was recorded. Excluded setup failures include early login, a missing contained ship after reboot and a missing target name. The private aim client now uses the updated name buffering header.

## Repeat passes · SWG-004 and SWG-071

Fresh restore of the same backup in slot 7. `ravager-stage` at 11:47:23 passed 46/46 and `ravager-fit` at 11:48:58 passed 7/7. The build hash matched the earlier SWG-068 binary. Each trial uses the same refit, assisted aiming, two IFF activations and a fresh encounter. Each pair has one launch, no repair or logout between passes, and reacquisition of the original Corvette ID. The final check occurs on arrival above the encounter. Distance is client path length.

| Start | Outcome |
| --- | --- |
| 11:49:40 | `ravager-repeat` 18/18. Three attempts per pass, three then two component hits. Health fell from 100% to 59% then 27%. IFF starts 68.673 s apart. Exit paths 3,449 m and 1,186 m without exit corrections. Survived 32 damage events with a minimum armor reading of 0%. |
| 11:57:27 | `ravager-deplete` 18 passed, one failed. Five attempts per pass, five damage events down to 17.57%, then one to 2.86% and a destruction message for slot -1. Survived both passes. Four corrections on the first exit. |
| 12:06:20 | `ravager-deplete` 19/19 with SWG-071. Five hits down to 14.82%, a sixth down to about 0.03%, then event 6290 identified the destroyed first shield generator (slot 2). Both passes survived. IFF activations 71.204 s apart. Exit paths 3,445 m and 1,291 m with one correction on the first exit. Lowest reported armor 48.4%. |

The original depletion check expected a zero-percent hit. At zero, the server sends a component destruction message instead. It used the first collision slot, which can identify the hull even when another part was destroyed. The updated `SpaceCombatManager` forwards the damaged slot to that message. The evidence reader requires a fresh event with a nonnegative slot on the named target. The private comparison build is `ad590a44faaeb3a84195c012608e744bf9d902ee5f101874eeb4add419ae2d54`. This change affects reporting only.

These runs establish that one vulnerable refitted X-wing can destroy a shield generator and leave the encounter with assisted aiming. The staged equipment, automated targeting and variable incoming fire limit conclusions about ordinary solo difficulty. No Corvette kill, reward or change to ship statistics. The next comparison should check what happens after the first shield loss.

## Tier 2 practice and training · SWG-058 and SWG-070

The same ordinary pilot flew the same prototype Z-95 from Mining Outpost. The first Lok assignment and two duty waves had earned 18,768 space XP since the last lesson. The totals below omit any unused Tier 1 balance. Each counted kill pairs the selected Scrapper's destruction with a fresh space XP grant. A failed flight can retain earlier kills.

| Start | Flight result | Confirmed XP since Tier 1 |
| --- | --- | ---: |
| 12:42:20 | Reached the patrol near Lok point 3 before the first spawn. No target on the initial flight or the 12:44:52 contact check. The client now waits up to 370 seconds for the first contact. | 18,768 |
| 12:45:32 | Nine kills, 26,049 XP and 891 loot credits. Lost a component at 96% chassis. The tenth target survived. No damage on the 12:55:52 retry. | 44,817 |
| 12:57:26 | Jumped to Dantooine, flew 5,853 m without a correction and confirmed the 100-credit full repair. Seven checks passed. | 44,817 |
| 12:59:58 | Five kills, 14,168 XP and 484 credits. A component loss stopped the sixth pursuit after one burst. The 13:04:24 retry did no confirmed damage. The 13:05:39 return attempt reached Dantooine ground instead of the expected station approach. | 58,985 |
| 13:06:51 | Relaunched from Mining Outpost, confirmed another 100-credit full repair and jumped back. One kill, 2,844 XP and 81 credits. 11 checks passed. | 61,829 |

The five practice logs contain 15 unique kills, 43,061 space XP and 1,456 credits. The 13:08:27 return passed all ten checks including Mining Outpost coordinates. The 13:10:57 flight to the Rebel base covered 6,879 m without a correction and passed five checks.

At 13:13:05 the room client walked the ordinary pilot to Vrovel. All 12 checks passed. The four-option training menu appeared, Starships II was learned (`pilot_rebel_navy_starships_02`) and Vrovel issued `escort/vortex_mission_2` once. Reopening showed the active assignment. No repeated 5,000-credit payout. See the Yavin flight and second payment below.

The 13:14:05 flight back to Mining Outpost covered 6,878 m with zero corrections. All five checks passed. Both processes are stopped on the retained `codex-pilot15` checkpoint. Resume with `yavin` in `scenarios/jtl/ORDINARY-PILOT.md`.

## Star Ravager follow-up · SWG-004 and SWG-072

Private SWG-071 build and refit as above. The 12:42:00 staging passed 46 checks and the 12:43:28 refit passed seven. Each measured attempt used a fresh encounter with the same X-wing, ordinary shot origins, automated lead and no invulnerability in flight. These are assisted combat measurements. They do not establish an earned solo win or warrant changing ship statistics.

| Start | Pass one | Pass two | Outcome |
| --- | --- | --- | --- |
| 12:44:10 | Five component hits, slot 2 destroyed, 3,444 m exit | Eight in-range attempts at slot 3, no damage | 56 incoming damage events, pilot lost |
| 12:53:46 | Five component hits, slot 2 destroyed, 4,064 m exit | Changed approach angle. Eight in-range attempts at slot 3, no damage | 51 incoming damage events, pilot lost |
| 13:05:40 | Six component hits, slot 2 destroyed, 3,426 m exit | Ten in-range requests at the engine after losing the reactor, capacitor and front armor. No component damage | 46 incoming damage events, pilot lost |
| 13:13:06 | Six component hits, slot 2 destroyed, 4,052 m exit with one correction | No lost parts at re-entry. Slots 1 and 0 destroyed, two more hits while aiming at slot 9 | 47 incoming damage events, pilot lost. No journal win, XP or loot |

Excluded the 12:52:22 relaunch. The control device was visible without the contained ship and the jump never started. The runner now gates repair and launch on the ship ID. The report reader handles a skipped ship check without treating it as a return. Both failed flights above were audited again.

The initial route inferred a second required shield from the model. Earlier Vortex probes on December 13 at 11:05:35 and 11:45:41 both selected shield_0, engine, reactor and bridge, in that order. The probe queries targetable parts. The revised test checks slots 2, 1, 0 and 9 and requires a prompt destruction, the Rebel journal win and survival.

The higher withdrawal on the final trial kept the X-wing's power intact through the start of pass two. IFF started at 314.771 s. The same Corvette lost its engine at 328.753 s and reactor at 332.152 s. The bridge burst started at 333.280 s. The last two component hits went from full health to 76.72% then 48.58%. Hit messages do not identify the slot, so the remaining health is inferred from the aim and sequence. There was no slot 9 destruction event. The X-wing lost its capacitor at 334.355 s and was destroyed at 337.157 s.

The runner issued ten requests per engine and reactor burst, continuing for 0.625 s and 1.128 s after the respective destruction events. The next useful comparison is to switch targets promptly on confirmed loss and repeat with the same equipment. A single near finish with assisted aim gives too little evidence to tune the Corvette's health or damage.

## Yavin escort and return · SWG-058 and SWG-075

The earned pilot resumed after a sandbox restart at Mining Outpost with the same prototype Z-95. The assignment, escort and turn-in reports identify one character. The independent `yavin_evidence.py` audit found two alerts, a journal win and exactly one 5,000-credit payment.

| Start | Result |
| --- | --- |
| 13:23:27 | `ordinary-yavin` passed 7 required checks. Reached the rendezvous after 9,945 m without a correction. Followed the Rebel Scientist through two waves about 70 seconds apart. The lowest armor readings were 65.24% on the scientist and 46.33% on the player. Neither showed chassis damage. No kill XP during the escort. |
| 13:30:43 and 13:33:14 | `yavin-return` 10/10, `travel-base` 5/5. Landed at Mining Outpost and flew 6,879 m to the base. |
| 13:35:23 | `yavin-report` 6/6. Vrovel paid once, then offered duty on reopening. The next assignment requires another Tier 2 skill. |
| 13:36:22 and 13:38:31 | `travel-mining` 5/5. Station confirmed the 100-credit full repair and Mining Outpost landing. The repair run passed 14 checks and failed its last one because the 761 m approach had one correction. Pilot retained at Mining Outpost with both sandbox processes stopped. |

The TIE fighters lost components at approximately 13:28:43 and 13:29:56. During the later atmospheric flight, 94 loot credits and 2,976 space XP arrived at 13:33:43 and 131 loot credits arrived at 13:34:55. The timing matches the five-minute disabled ship timer. The messages have no originating object ID. These awards are separate from Vrovel's payment.

The local `DestroyDisabledShipTask` now skips detached ships and ships leaving via hyperspace before scheduling combat notifications. `SpaceEscortScreenplay` cleans up the escort marker with its attackers while the owner is still known. Compiled tests exercise an active disabled ship, a removed ship, hyperspace, recovery and prior destruction. The Lua regression exercises successful departure, reset, missing ships and late callbacks. The flight above predates both changes. See the delayed reward replay below for the corrected build.

## Star Ravager win · SWG-004 and SWG-072

Same SWG-071 server hash, private client, staged X-wing and assisted aim. Staging passed 46/46 at 13:24:58 and refit passed 7/7 at 13:26:18. The client checks for the selected component's destruction on the selected ship before each further request. The interval stayed at 390 ms.

| Start | Result |
| --- | --- |
| 13:26:53 | 15 checks passed, four failed. Destroyed the shield. Three engine hits in ten requests, down to 49.31%. Pilot lost. |
| 13:35:25 | Fresh encounter after restart and ground check. Increased the engine request limit to 18. Passed 23/23. The X-wing used seven shield requests, 12 engine, nine reactor and four bridge. The same Star Ravager lost slots 2, 1, 0 and 9. Bridge loss and Corvette destruction occurred in the same millisecond. The Rebel journal recorded the win 401 ms later. |
| 13:41:34 | `aftermath` reconnect found the pilot on Tatooine at 3599, -4780. Safe extraction remains unverified. |

The independent audit measured 226 ms from engine loss to the first reactor request and 334 ms from reactor loss to the first bridge request. No requests targeted already destroyed parts. The client recorded 316,049 combat XP and 1,063 loot credits. No trainer reward or Ace claim was tested. The X-wing lost its own reactor when the Corvette exploded, then its capacitor and shield 1.802 seconds later. The pilot was aboard at the final check 1.901 seconds after the kill.

One win establishes that the vulnerable refit can finish the fight with assisted aim. The raised engine limit and different incoming fire prevent attributing the win solely to switching faster. The narrow survival window warrants testing with earned equipment and manual aim before adjusting stats. No ship stats changed.

## Return to Lok after Yavin · SWG-058

The ordinary pilot carried at least 1,829 XP from the first lesson. The practice target of 58,171 excludes all prior Tier 1 surplus and the disputed 2,976 XP. Each counted award matches a distinct selected Kimogila ship destroyed on the same flight. The pilot used the same prototype Z-95 throughout.

| Start | Evidence | Conservative XP |
| --- | --- | ---: |
| 13:47:17 | Three kills, 8,568 XP, 315 credits. Fourth pursuit failed. The 13:54:04 service attempt found the pilot already on Dantooine. | 10,397 |
| 13:55:31 | 100-credit full repair and return to Lok. Added earned IFF Scramble on approach with a 61-second cooldown check. Nine kills, 25,727 XP and 830 credits. 27 checks passed. Stopped after losing a component. | 36,124 |
| 14:04:10 | Lost the ship during the Dantooine countdown. Ground arrival only. | 36,124 |
| 14:05:51 | Full repair at the same price. Nine kills, 25,413 XP and 915 credits. All 27 checks passed. | 61,537 |

The three practice logs agree on the same ordinary character and 21 distinct kills, earning 59,708 space XP and 2,060 loot credits. No component loss on the final patrol. At 14:16:47 the return to Mining Outpost passed 10/10.

At 14:19:20 the pilot flew 6,879 m to the base, 5/5. At 14:21:27 the three-option lesson menu appeared. Vrovel taught Components II (`pilot_rebel_navy_weapons_02`) once and issued the Yavin prisoner recovery mission (`recovery/vortex_mission_3`) once. Reopening showed an active assignment. No repeated Yavin payment. All 12 checks passed.

The 14:22:27 flight back to Mining Outpost passed 5/5. The 14:24:34 station visit confirmed the 100-credit full repair and landing. One correction on the unnecessary second approach failed the last check after 14 passes. The local route now reuses the station target after repair. At 14:26:31 the no-purchase landing test passed 10/10 from within hail range with zero corrections. The combined route still needs its next damaged-ship run.

## Delayed reward replay · SWG-075

A separate restore in `codex-yavin15` staged the previous Lok result and Starships II. Vrovel issued Yavin through conversation. Admin mode and invulnerability were off before launch. The private server included the two cleanup changes above and temporary timer logging. SHA-256 `b9af414e9170ae5124732b6af54bfbc56b5182983a82c328514c8f91316ede16`. No diagnostic logging was added to the checkout.

- 13:50:42. Won the escort without a disabled attacker. Failed the required loss check.
- 13:58:26. The initial scenario reported 16/16. Rejected by the event audit. The lost reactor was on the player's Z-95, so the clean observation period proved nothing about disabled TIEs. The revised scenario requires each wave's fighter ID, conserves the capacitor for the fighter and uses the private client's lead assistance.
- 14:11:50. Vulnerable Z-95, 16 matches and one failure. First fighter `281475001551773` lost its engine at 275.157 s. Journal win at 356.978 s. The server logged `JTL075 expired id=281475001551773 detached=1 jumping=1` with no destruction dispatch. The pilot remained aboard through 673.980 s. Zero space XP or loot credits after victory. This verifies one real callback. The second fighter retained its engine, so the two-attacker test failed.

- 14:24:52. Protected test pilot, 17/17. Protection isolated the two timers from damage to the test ship. Both fighters lost their engines, the first at 299.388 s and the second at 362.827 s. The journal recorded victory at 372.399 s. The independent event audit found both ships disabled at cleanup. The same pilot was aboard at 688.407 s. No XP or loot credits for the 316.008 seconds after the win.

The private server logged both expiries below. Neither ID reached the destruction branch.

```text
JTL075 expired id=281475001551346 detached=1 jumping=1
JTL075 expired id=281475001552180 detached=1 jumping=1
```

This confirms timer suppression in Yavin space on the corrected build. The original atmospheric flight remains on the earlier checkpoint. No live rollout.

## Star Ravager escape trials · SWG-004

Same private binary as the timer replay, separate restore without the escort Lua overlay. The staged refit, assisted aim, normal damage and request limits were unchanged. The pilot must see a journal win before leaving. The audit requires a fresh countdown, Tatooine **space** and the same X-wing after arrival.

| Start | Result |
| --- | --- |
| 13:49:08 and 13:50:28 | Staging 46/46 and refit 7/7. |
| 13:51:08 | 1,060 m second IFF. Lost after destroying shield, engine and reactor. Last reported bridge health 21.4%. No win or jump. |
| 13:59:26 | After restart, delayed the second IFF to 820 m. In-range requests during that window rose from 12 to 21. Slot losses 2, 1, 0, 9. Engine and reactor switches took 241 and 369 ms. Journal win 401 ms after Corvette destruction, 316,049 XP and 1,111 loot credits. Countdown began 972 ms after victory over the ship. Lost the X-wing after 22.014 seconds, then arrived on Tatooine ground. 23 checks passed and three failed. |
| 14:08:13 and 14:09:33 | Fresh restore for the withdrawal trial. Staging and refit repeated. |
| 14:10:09 | Destroyed the same four slots, 316,049 XP and 1,132 credits. Journal win after 399 ms. Flew 3,035 m to -4200 -200 -3300 with zero corrections. Two escorts followed the entire way. The X-wing survived 65.635 seconds from the kill, including 15.292 seconds of the countdown. Ground arrival, 24 checks passed and three failed. |
| 14:19:59 and 14:21:19 | New staged pilot, 46/46 and 7/7. |
| 14:21:54 | Same four losses, journal win, 316,049 XP and 1,166 credits. Lost the X-wing reactor 800 ms after the Corvette exploded. Flew 2,915 m clear. The server returned `no_hyperspace_ship_damaged`. The experimental flight during the countdown never started. 24 checks passed and one failed. |
| 14:30:36 and 14:31:56 | Repeated staging and refit on a new restore. |
| 14:32:31 | Destroyed all four slots and won the journal, earning 316,049 XP and 849 credits. Flew 3,064 m before the jump and 1,153 m during calculation. X-wing `281475001550576` arrived in Tatooine space and was still piloted 8.5 seconds later. **Rejected as a valid escape** despite the original 27/27. The engine was lost 600 ms after the Corvette exploded, before the jump. |

The closer second IFF at 820 m produced four journal wins in four trials on this staged refit with assisted aim. Across all five extraction trials there were **no verified escapes with functional propulsion**. Incoming damage varied and the attempts were not randomized. Keep ship values unchanged pending a valid return and comparison with an earned loadout and manual aim.

## Damaged X-wing control · SWG-080 and SWG-081

`ShipObjectImplementation::updateComponentFlags` can clear the disabled flag on a demolished engine. The jump command previously checked that flag alone after the chassis check. It now calls `isShipDisabled()`, which requires a functional engine and reactor. The separate destroyed-chassis message remains. The revised audit rejects the 14:32:31 escape. This first change checked jump eligibility only. See the later movement tests below.

Private server SHA-256 `16eb057dd0d655367a3df1f9cf2c1c2197cabbc25773cebf9261287a568c26fb`, same pilot and X-wing as 14:32:31.

- 14:42:56 and 14:44:02. Reconnect after restarting the sandbox timed out with a space zone insertion error. The retry found Tatooine space but no ship container. Neither is a valid test of the jump refusal. SWG-081 tracks this separately.
- 14:44:48. Grounded only the staged character in Mos Eisley. At 14:44:57 relaunched with the original damage. All three checks passed. The server returned `no_hyperspace_ship_damaged` and no countdown.
- 14:45:23. Grounded the staged character again. At 14:45:32 paid 8,106 credits for a full repair with admin mode off. The same ship launched, started the countdown and entered Kessel, 5/5.

## Yavin prisoner recovery · SWG-058, SWG-082 and SWG-086

The earned pilot `281475001550422` retained the prototype Z-95 `281475001550456` in `codex-pilot15`. The waypoint client tracks only the pilot's own current mission markers and uses the normal firing action. The first two attempts exposed different faults.

| Local start | What happened |
| --- | --- |
| 14:58:34 | The first waypoint build saw the Yavin scene, target waypoint and two marked ships but missed a step reply. The run was interrupted without a verdict. Rebuilt both event producers with the separate event descriptor from SWG-023. Left Yavin and landed 10/10. The flight to the base reached its destination with one correction. Its strict check failed. At 15:05:04 Vrovel reissued the failed mission once, 6/6. |
| 15:08:06 | On private build `8e49342ed8f5`, transport `281475002153876` lost its engine. Boarding started after 30 seconds. The second timer removed the hostile marker but never marked the ship friendly. The server stack showed an out-of-bounds access during the native faction exchange. Eight required checks passed, one failed. |
| 15:15:19–15:20:53 | Leaving the sector failed the unfinished mission. Landed 10/10. Travel to base 5/5, retry 6/6 at 15:19:58, return to Mining Outpost 5/5. No journal reset. |
| 15:24:31 | Private `2c73d8422525`, 11/11. Transport `281475002209816` lost its engine at 250.146 s. Disable notice at 250.346 s, boarding at 280.346 s, hostile marker removed at 310.346 s, same ID marked friendly at 312.347 s. Surviving original escort eliminated at 329.372 s. Attack notifications at 390.340 and 470.348 s. A survivor from the first wave was still marked with the second wave. |
| 15:35:44–15:39:43 | The attempted Yavin return found the pilot already on Dantooine, so its space precondition failed. Travel to the base 5/5. Vrovel paid once, 6/6. Reopening the conversation showed the duty menu with no second payment or assignment. At 15:40:48 the return flight to Mining Outpost passed 5/5. |

The three friendly waypoints arrived in order at 312.347, 425.279 and 497.294 s. Recovery succeeded at 587.313 s and the journal recorded victory at 588.318 s. The assignment, flight and turn-in audit confirmed the same character throughout and **one 5,000-credit payment**. Combat separately awarded 6,665 XP and 189 credits. The native change exchanges the complete allied and hostile lists. The Lua changes keep outstanding escorts and attackers separate, enforce checkpoint order and reject stale callbacks. Mission timing, waves and rewards remain as configured.

**Balance limitation.** The Z-95 lost its engine at 428.030 s and reactor at 490.466 s. The first and last server position updates between engine loss and victory were 4,451.5 m apart. The journal depends on the transport reaching safety. This was a real payment test but cannot prove a powered escort. The revised runner stops issuing pursuit requests on drive loss and records whether the transport still completes the route. The evidence reader reports propulsion separately from payment.

## Disabled movement and station repair · SWG-080

The server previously accepted a sequence of small position updates with a demolished drive. The space movement callback now holds position, stops active movement and sends authoritative corrections until propulsion works again. Atmospheric travel is unchanged. The jump task rechecks drive health during calculation and before sector transfer. If the client has already started the jump scene, the server completes scene setup in the original system. A late failure after transfer must still deliver destination objects and mission notifications.

| Local start on `codex-pilot15` | Result on private `f259928d6271` |
| --- | --- |
| 15:45:04 | Requested 180 m of flight. All 12 position echoes were stationary within rounding. The test expected the component warning but the relaunch had a destroyed chassis. Correct refusal, failed assertion after three matches. |
| 15:45:53 | Same ship, same attempt. 4/4. Twelve echoes, 0.27 m displacement, explicit chassis refusal and no countdown. This control tests the chassis branch. The earlier X-wing tested the damaged-component branch. |
| 15:46:19 | Hailed Dantooine station from the launch position without moving. Full repair for 100 credits, 6/6. |
| 15:46:33 | Repeated the same 180 m request with the same pilot and ship. 2/2. Twelve server echoes, 180.11 m displacement, no corrections. At 15:47:01 the pilot entered Lok via a normal countdown. |

The compiled controls use the production eligibility checks and callbacks with engine doubles. They cover engine and reactor failures, repairs, stationary rounding, atmospheric travel, failure during route calculation and both sides of sector transfer. Passenger scene handling here is an offline result.

## Star Ravager exits with a working drive · SWG-004 and SWG-083

These four runs use a fresh staged Rebel assignment and the same seven-part X-wing refit. Each used automated lead and component aim, vulnerability enabled, and ordinary installation, damage and cooldown rules. No balance values changed. The route used the second IFF Scramble at about 820 m, then withdrew after the kill and kept moving during the outbound calculation. The covered variant added one more 15-second scramble immediately before the jump.

Each run destroyed slots 2, 1, 0 and 9 in order, won the Rebel journal, received 316,049 space XP and kept the same X-wing through arrival in Tatooine space. Each had at least 2 km of server-confirmed movement between victory and jump and 1 km more during the countdown. The pilot reached the two requested points within 1 m on all four flights.

| Start and sandbox build | Plan | Checks | Whole-flight hits | Withdrawal hits | Countdown hits | Loot credits | Losses |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| 14:53:24 · `b8264661938d` | Running | 27/27 | 39 | 2 | 21 | 1,132 | Capacitor lost 339 ms before arrival, lowest reported hull 94.9% |
| 15:08:42 · `b8264661938d` | Covered | 28/28 | 12 | 0 | 0 | 1,159 | No lost slot, lowest reported armor 84.3% |
| 15:46:38 · `39867e0f55e1` | Covered | 28/28 | 17 | 0 | 0 | 1,242 | No lost slot, lowest reported armor 19.0% |
| 16:01:03 · `175b9daf8b9f` | Running | 27/27 | 33 | 0 | 14 | 907 | No lost slot, armor depleted |

Hits count decreases in the pilot's shield, armor, component or hull health. One attack can affect more than one layer. The first flight predates the encounter cleanup change. The last two include the space movement and countdown guards. On reset or failure the encounter now clears its own ships, and a callback from a previous encounter cannot remove a replacement. On victory surviving escorts continue pursuing the pilot. Their disable timer stays at 90 seconds and normal out-of-range despawn is re-enabled.

| Start | Ranges to the two pursuers at jump request | Last ranges before arrival |
| --- | --- | --- |
| 14:53:24 | 871 and 904 m | 319 and 335 m |
| 15:08:42 | 922 and 994 m | 1,060 and 1,164 m |
| 15:46:38 | 976 and 1,011 m | 1,152 and 1,193 m |
| 16:01:03 | 963 and 992 m | 367 and 382 m |

Ranges are estimates from the last pilot position and mover updates less than two seconds old from ships observed firing after the win. On both covered returns the pursuers were still over a kilometer away when the pilot left, even though IFF had already expired. On the two running returns the pursuers closed inside 400 m. These are two trials per route with varying combat damage. Keep current ship values pending hand-flown checks and an earned loadout. The journal and return checks do not include the subsequent admiral's debrief or mastery.

## Post-extraction login and relaunch · SWG-081, SWG-084 and SWG-088

On the first extraction, the warm reconnect at 15:00:42 still had a pilot seat. A full restart led to conflicting zone updates and a timeout at 15:03:40. The next login at 15:04:52 placed the pilot in space without a ship. Separately, the 15:02:02 server start had failed during template loading. The same binary started on retry at 15:03:05. No cause for the startup failure has been established.

Loading the saved fighter can land its pilot at the original port. The login callback had been using the old space zone even after that happened. The first fix on `18a33964f441` returned the pilot to the ground at 15:17:38 and 15:24:53. Relaunch was possible but the fighter was missing from the first datapad view. A 15:18:13 attempt timed out entering the scene. Later warm login confirmed the seated pilot. In the 15:32:45 diagnostic run the delayed storage completed after the first inventory had already gone out.

`SelectCharacterCallback.h` now resolves the final zone before sending the scene. `StoreShipTask.h` can finish storage before inventory delivery for the grounded owner's empty fighter. It verifies the device and ship under lock. It skips occupied ships, interiors, unrelated devices and reassigned ships. The normal warm reconnect still uses the existing seat.

| Warm login | First login after restart | Private server | X-wing | Result |
| --- | --- | --- | --- | --- |
| 15:35:47 | 15:39:43 | `1e4f360dadfc` | 281475001550571 | 2/2 |
| 15:40:52 | 15:42:36 | `1e4f360dadfc` | 281475001550571 | 2/2 |
| 15:55:31 | 15:57:06 | `175b9daf8b9f` | 281475001550581 | 2/2 |
| 16:08:16 | 16:09:53 | `2ae336b85303` | 281475001550859 | 2/2 |

The raw event audit paired each warm pilot and ship with the cold login at Mos Eisley (3599.894, -4780.449), the child under the control device, the launched ship and its occupied seat at least seven seconds later. The first two pairs reused one fighter. These checks cover a solo X-wing in the headless client. Occupied ships and device changes are covered separately with compiled test doubles.

## Repair access on a disabled launch · SWG-080 and SWG-092

At 16:05:03 the ordinary pilot lost the engine on the eighth Lok target. At 16:14:55 a ground check failed because the pilot was still in Lok. The 16:15:18 contact check found the station almost 9 km away. The 16:16:20 drive test passed 4/4. The hull was still at 85% after further damage. Thirteen server echoes showed 0.35 m of movement on the 180 m request. The server refused the jump with the component warning and no countdown. At 16:16:58 the pilot was back at Mining Outpost.

The 16:17:09 relaunch placed the disabled Z-95 at (1863, -1395, -6599) in game coordinate order. The station at (1358.93, -741.97, -5901.79) was over 1 km away. The client reported a 435 m approach and 28 corrections. Server position stayed fixed and the station returned its out-of-range screen. The three independent random offsets of up to 750 m can exceed the strict 1,000 m hail limit on a diagonal.

The launch now checks the disabled state under the ship lock in `ShipControlDeviceImplementation.cpp`. If necessary it moves the launch along the same line to 600 m from the nearest local repair station. A disabled ship stays on the ground with an explanation if there is no local station. The rule leaves ordinary powered launches, atmospheric flight and the station communication range unchanged.

| Start on `75cbe120a75f` | Observation |
| --- | --- |
| 16:23:27 | First login after restart found the same pilot and device at Mining Outpost. |
| 16:23:44 | Same Z-95 launched 599.97 m from the station. Twelve server echoes, 0.18 m movement, destroyed-hull warning, no countdown, 5/5. |
| 16:24:13 | Hailed without moving. Full 100-credit repair confirmed, 6/6. |
| 16:24:33 | Same ship jumped to Lok, found a patrol and earned 2,741 XP, 5/5. |

The compiled test uses all eight extreme offsets at each of the eleven stock origins, including tutorial and the shared Corellia and Naboo sectors. It checks the launch logic for a demolished engine, absent reactor and destroyed hull, as well as working ships, atmospheric launches, missing stations and distant stations. Only Dantooine was retested with a disabled ship on the running server.

## Earned Procedures II and the next briefing · SWG-058

Vrovel's first recovery receipt at 15:39:43 led back to the duty menu. The earned pilot had 1,537 XP left from Components II and received 6,665 XP in the prisoner mission. Each patrol award below follows a selected ship's destruction. An interrupted patrol retains its earlier awards. No ship ID was counted twice.

| Lok start | Selected kills | Confirmed space XP | End of attempt |
| --- | ---: | ---: | --- |
| 15:47:01 | 4 | 11,457 | Lost slots 5 and 2 on target five. The 15:53:00 service attempt found the pilot returning to the ground. |
| 15:54:12 | 7 | 20,047 | Paid 100 credits before departure. Lost slot 6 on target eight. Returned for service at 16:02:18, paid 100 credits and stayed in Dantooine space, 7/7. |
| 16:05:03 | 7 | 20,061 | Lost the engine on target eight, 233 XP short. See the relaunch and repair checks above. |
| 16:24:33 | 1 | 2,741 | No incoming damage, 5/5. |
| **Total** | **19** | **54,306** | **62,508 XP accounted for including carryover and mission combat.** |

The 16:26:27 return landed at the Mining Outpost coordinates but failed the strict approach test with three corrections in the 5,822 m leg. At 16:29:13 the 6,879 m flight to the base passed 5/5 without a correction. At 16:31:21 the ordinary pilot selected Procedures II from two remaining skills. The server sent the skill grant and issued `inspect/vortex_mission_4` on the next conversation. A further conversation showed the active assignment. All 12 required checks passed. The extended evidence audit paired the retry, win, payment and lesson across four logins. It found one 5,000-credit receipt, one Procedures II grant and one inspection assignment, with no staged commands. The inspection flight is still outstanding.

The 16:32:19 trip back to Mining Outpost passed 5/5. A final login at 16:34:26 found pilot `281475001550422` and the original prototype `281475001550456` under its control device on the ground. The private slot 6 server and database are stopped here. Resume with `inspect/vortex_mission_4`. Every further recovery replay uses a separate disposable pilot.

## Separate Yavin replays · SWG-063, SWG-082 and SWG-086

These use fresh restores of `codex-ravager15` with the pilot scripts. Earlier lessons, faction and prerequisites are staged on the disposable account. The tester accepts prisoner recovery from Vrovel, turns off protection and GM mode and logs back in outside Mining Outpost. The pilot only pursues a transport whose object ID is on the mission list. No in-flight setup is permitted.

| Staging and flight | Ship and build | Result |
| --- | --- | --- |
| 16:12:35 and 16:14:19 | Quick Launch Z-95 on `2ae336b85303` | Staging 9/9. Hit the transport 55 times across shield and armor. No component damage, no disable. Six passed, one failed. |
| 16:35:11 and 16:36:12 | V3-FX prototype on `75cbe120a75f` | Staging 14/14. 77 damage events including two component hits. The last showed 66% remaining. Six passed, one failed. |

The fixed 90-burst limit cut off the second flight less than two seconds after fresh component damage. Both approaches reported zero corrections, but the client recorded 118 and 101 corrections during the rest of the flights. The runner now stops after 60 seconds without fresh transport damage, with an overall seven-minute pursuit limit. It also stops on loss of the drive, target marker, or target ship and on the disable notification. The journal checks still require boarding, the same transport returning to the mission list, all three waypoints and victory.

### Propulsion and the last waypoint

The 16:53:40 V3-FX setup passed 14/14. The 16:54:41 pursuit used `75cbe120a75f` with recovery script `9f1a0693a3`. The pilot launched the issued device `281475001550634`. After 71 bursts the transport was disabled. Both delays were 30 seconds. The three ordered points, two waves and win were present, with 11 scenario matches. The pilot received 48 damage events and lost the engine at 564.277 s. No further flight or firing followed. The transport reached safety and the journal awarded victory at 688.178 s. **The powered-flight audit failed**. The runner skipped the optional cleanup observation.

The next overlay, `a033f47f89bb`, binds the one-second completion and two-second failure callbacks to the exact ship ID. A destruction notification cannot fail a retry before its transport spawns. A destruction committed first prevents a later arrival from awarding success. An arrival committed first suppresses the conflicting destruction notice. The engine doubles in `recovery-arrival.lua`, `recovery-cleanup.lua` and `havoc-arkon.lua` check these orders, abort, a replacement ship and the fallback quest if the transport is lost during capture. The timing conflicts were identified in review and exercised in these tests.

At 17:07:55 the new V3-FX staging passed 14/14. The 17:08:56 flight on `75cbe120a75f` with `a033f47f89bb` used `--formation --watch`. The pilot disabled the transport in 61 bursts, waited 30 seconds each for boarding and capture and stayed with the prisoners instead of chasing either new wave. Five markers were present together. The escort took 299.864 s. The Z-95 suffered 47 damage events and lost its engine at 561.8 s and shields at 562.8 s. While the current approach finished, the client reported 11 corrections. All 13 subsequent server position samples before victory were identical. The transport finished at 677.120 s. The journal win and empty marker list followed one second later. Eleven checks matched. **The propulsion check still failed**, so the timer observation did not start.

### Wider escort and disabled-ship timing · SWG-075, SWG-080, SWG-082 and SWG-086

The 17:39:09 V3-FX setup passed 14/14. At 17:40:10 the pilot disabled transport `281475001550708` in 30 bursts. Boarding took 30.002 seconds and capture another 30.000. All six markers were present together. The original TIE `281475001550711` lost its engine at 334.822 s. Its destruction was reported at 635.312 s, 300.490 seconds later. The pilot received 124 loot credits and the escort-cleared notice 201 ms later, while the mission was still active. This is a positive control for an in-zone kill. The timer was already finished by the time the prisoners escaped.

The pilot followed on the negative X side, about 1.5 km out. Near buoy two, six shooters outside the mission list were visible between 122 and 344 m away while the mission ships were about 1.5 km away. Twenty of the 26 pilot damage events fell between 293.8 and 316.6 seconds into the escort. The front armor and gun failed later. The last IFF was active at 644.017 s. Reactor loss at 704.1 s stopped the fighter 7.3 seconds before the transport finished the 394.608-second route. The pilot had covered 6,220.5 m of displacement, with 1,032.2 m separation at arrival. The last two server positions were identical after reactor loss. Eleven checks matched, the journal win arrived at 712.383 s and the marker list emptied. **The powered arrival failed** and the runner skipped the observation.

The revised `--wide` route moves to the other flank, outside the central Imperial patrol. It follows only the marked ship's own updates and the current buoy. It reserves the last IFF for the final 850 m and issues short movement requests near arrival.

### Powered arrival and cleanup · SWG-075, SWG-082 and SWG-086

**18:09:43 staging 14/14, 18:10:44 flight 12/12.** A separate vulnerable pilot on `codex-ravager15` used the V3-FX starter on `75cbe120a75f` with recovery script `a033f47f89bb`. The earlier assignments were staged. The pilot disabled the prison transport in 63 short bursts. Boarding took 30.001 and 30.000 seconds. The transport changed sides, flew all three legs and escaped after 427.001 seconds. Two waves added four attackers and the marker count peaked at six. The pilot took 32 damage events and lost the capacitor and shield, kept both engine and reactor, and finished 761.4 m from the prisoners after 7,366 m of displacement.

The escort TIE was disabled at 387.308 seconds and paid 86 credits at 687.758 seconds, while the mission was active. The mission list cleared at victory. The same pilot remained aboard for 316.970 seconds with zero damage, further mission fire, rewards or wave alerts. **No disabled attacker was still marked at victory.** This confirms a powered finish and clean departure. The earlier scientist escort is the direct evidence for timers pending after victory. The earned pilot's inspection assignment was untouched.

## Corvette aim and equipment controls · SWG-004

Each run below used a separate restore on `75cbe120a75f` with the Kessel scripts, the same Rebel assignment, a vulnerable X-wing and automatic lead. The auditor binds each pilot, control device and ship to the recorded assignment. It checks all seven item IDs and template CRCs through removal and reinstallation with admin mode off, actual firing intervals and the protection bit on each ship check. A successful extraction also requires fresh cockpit containment in a single outbound scene and a stable seat after at least seven seconds. All four earlier wins pass this stricter audit. The 14:32 run with engine loss still fails.

| Fit | Rear armor HP | Total mass | Seven listed prices | Costs if the Vortex items in this fit were earned | Request interval |
| --- | ---: | ---: | ---: | ---: | ---: |
| Reference | 1,269.6 | 85,675.85 | 485,000 | 485,000 | 390 ms |
| Light | 160 | 77,080.85 | 412,500 | 410,000 | 390 ms |
| Vortex | 160 | 93,460.85 | 462,500 | 310,000 | 475 ms |
| Taim | 160 | 98,316.35 | 462,500 | 310,000 | 390 ms |

Mass and HP use the component templates. Prices come from `custom_scripts/screenplays/starship_vendor.lua` and exclude the X-wing deed (100,000 credits) and repairs. The reference uses the SDS Boltdriver and KSE Handcrafted rear armor. Light changes only that armor to Vortex's Tier 1 Incom Ultralight. Vortex also fits the Tier 4 Incom Tri-Cannon. That change alone on the reference fit would give 102,055.85 mass against a 100,000 limit. The ordinary pilot earned the Tier 1 armor. These comparisons staged all seven parts and the X-wing. They do not establish an earned Tier 4 build or a purchase.

Taim changes only the Light control's shield, using the Tier 4 Taim & Bak Military-Grade Shield Generator. The template gives 2,433.41 points per facing against 1,323.77 for the FX27. Using both the Tri-Cannon and this shield would give 114,696.35 mass with the other five parts held fixed.

| Flight | Evidence |
| --- | --- |
| 16:28:00 · Center | Reference fit with automatic lead, the same part selected and all three aim offsets zero. Eight in-range requests during IFF, zero target damage and 47 pilot damage events. The shield survived. 11 passed, 3 failed. |
| 16:46:07 · Vortex | Staging 46/46 at 16:44:11 and refit 7/7 at 16:45:31. Seven in-range requests, five damage events and shield destruction. The pilot lost the capacitor at 319.202 s, 559 ms before the second IFF. All 18 subsequent engine requests were impaired. 42 pilot damage events and the X-wing was destroyed. 15 passed, 4 failed. |
| 17:25:37 · Light | Staging 46/46 at 17:23:42 and refit 7/7 at 17:25:01. **28/28 including extraction.** Eight and 29 in-range requests, 6 and 15 component damage events. The X-wing took 17 damage events, lowest armor 39.9%, no slot loss. 316,049 XP and 1,212 loot credits. |
| 17:55:41 · Vortex | Setup 17:53:46, refit 17:55:06. **28/28 including extraction.** Seven and 20 in-range requests with 5 and 11 component damage events. 19 pilot damage events, minimum armor 17.3%, no slot loss. 316,049 XP and 1,003 loot credits. |

The first Vortex loss measures survival. It cannot measure second-pass Tri-Cannon effectiveness with an intact capacitor. The measured gaps within bursts were 390–391 ms on the reference and 475–476 ms on this Vortex flight. The request interval includes 50 ms beyond the template refire time. No equipment or encounter values changed.

### Exposure on the second pass

The replay reader measures from the second IFF activation. The first column of hits starts at reacquisition. The last column of hits stops on destruction of either ship and excludes withdrawal. Each drop in a health layer counts once. In-flight shots can still produce hits while IFF is active.

| Flight | Approach hits | Hits during IFF | Hits after IFF | First aim | Bridge loss |
| --- | ---: | ---: | ---: | ---: | ---: |
| 14:53:24 | 4 | 0 | 9 | +6.954 s | +18.201 s |
| 15:08:42 | 4 | 1 | 4 | +6.954 s | +17.412 s |
| 15:46:38 | 9 | 2 | 4 | +7.203 s | +16.250 s |
| 16:01:03 | 10 | 2 | 6 | +7.203 s | +18.149 s |
| 16:46:07 | 13 | 0 | 27 | +7.454 s | Survived, capacitor already lost |
| 17:25:37 | 4 | 0 | 8 | +6.953 s | +18.207 s |
| 17:55:41 | 8 | 2 | 3 | +7.204 s | +16.550 s |

All four previous reference flights finished the bridge between 1.250 and 3.201 seconds after IFF expired. This leaves limited time for the last approach and component switches. An earlier activation would expose more of the final pass. The center control never reached a second pass. On the Light run, the server reported ship destruction and bridge loss at 336.769 s, in that order. The reader counts the bridge notification in the same millisecond, excluding later combat and the withdrawal.

### Light armor extraction · SWG-004, SWG-080 and SWG-083

The 17:25:37 flight used build `75cbe120a75f` and Kessel overlay `fbb62836d99f`. The same X-wing `281475001550814` killed the Star Ravager and reached Tatooine space. It withdrew 2,918 m, used a third IFF and continued another 1,153 m during the calculation. Both legs had zero corrections and no hits. One ship was seen firing in pursuit. Its estimated range increased from 872 to 1,015 m. The first shield sample was 100%. The flight passed the raw slot, component timing, vulnerability, movement, fresh cockpit and stable seat checks.

### Mos Eisley return · SWG-063 and SWG-097

The 17:32:53 `ravager-home` reconnect saw the original X-wing at the jump point in Tatooine space. The pilot flew 12,670 m with zero corrections, hailed Tatooine station, selected Mos Eisley and accepted clearance. All 11 checks passed. The ground scene and position query agreed on (3600, -4785). The fighter was stored inside the original device `281475001550815`. No teleport, repair or admin action was issued.

The first independent audit found two details about the headless client. The initial scene arrived before the event stream began at login. The original event, including its index, was saved by the first successful assertion. The ground position query still reported the pilot inside the stored ship. At 17:37:14 a new login found the pilot on foot at the same coordinates, with the same fighter in the same device. The pilot launched without a restart or repair and held the same seat for seven seconds, 2/2. The combined audit requires this extra proof for the old client. It reports the stale reading separately.

`PlayEvents.h` and `ZonePacketHandler.cpp` now invalidate a cached fighter when the same player changes from space to a ground scene. There is no synthetic server message. The private test client rebuilt with the matching packet reader. The compiled check covers a real cockpit, a different cell, a chair, missing objects, another pilot, atmospheric flight and space-to-space travel.

### Vortex repeat · SWG-004 and SWG-080

On the second trial the Tri-Cannon destroyed all four required components with the capacitor intact. The bridge fell 1.550 seconds after the second IFF ended. The 23 measured within-burst gaps were 475–476 ms. X-wing `281475001550749` withdrew 2,941 m and flew another 1,153 m during the jump calculation. Both legs had zero corrections and zero damage events. No pursuer was seen firing. The server awarded loot and XP once each 200 ms after the kill. The other Vortex trial lost the capacitor before firing on the engine. These outcomes establish a viable option with assisted aim and variable risk on re-entry.

### Linking the reports · SWG-099

Reusing a slot can reproduce the same pilot and fighter IDs. Pairing 13:24:58 staging with the 14:52:48 fit and 14:53:24 flight incorrectly passed the old audit. The revised readers check the original DevKit action journal for the run IDs and order, sandbox, result, scenario and tester. They reject a restore or removal in between. The combat and replay readers also reject extra runs and restarts. The cold pair requires exactly one stop and start. The mixed example now fails. The earned recovery, the four original extractions and cold pairs, the Light return and the second Vortex exit pass.

### Direct check of the landing fix · SWG-063 and SWG-097

At 18:03:49 the private client with the cockpit fix (`8cbfb9230137`) rejoined the Vortex pilot in Tatooine orbit. The 12,668 m approach had no corrections. The station cleared the pilot for Mos Eisley, 11/11. The ground scene cleared cockpit `281475001550749` and the next location reported no container. The same X-wing was in control device `281475001550750`. No additional login was needed to confirm the landing. At 18:07:44 the independent port login found the pilot on foot at (3600, -4785) and launched that fighter without repair or restart, 2/2. All five reports passed the identity and lifecycle checks together.

### Dealer comparison status

The generated Taim basket lists seven parts at 462,500 credits. The dealer tests check menu choices, the buyer's cash and bank balances, and a separate removal event for each exact item on final installation. The private client compiled and the three fixture tests passed. Testing stopped before the dealer purchase or Taim flight. All six successful extractions used staged parts.

## Reproduction

From DevKit, see `scenarios/jtl/ORDINARY-PILOT.md` for the earned campaign and separate badge audit, and `scenarios/jtl/ENDGAME.md` for crew, vulnerable combat and post-repair checks. Run `python -B -m unittest discover -s tests -p "test_jtl*.py"` in WSL (219 passed). From the Solo root run each `docs/jtl/tests/*.lua` in a fresh Lua 5.3 state (24 suites passed).

SWG-078 tracks recurring Lua `getTemplate` errors on the headless clients. The progression and timer checks use received object IDs, skill and journal messages, and server observations. These tests do not establish correct client template display.
