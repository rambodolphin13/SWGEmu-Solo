# Port plan: the six missing JTL squadrons (+ RSF tier 4) from Stardust 3

Status: **plan; owner answered the five decisions (§4) on 2026-12-10.** Nothing has been copied into the checkout
yet.

Source: github.com/levarrishawk/Stardust-3, branch `unstable` at `97fceed36` (forked from upstream at `694c0c5d4`,
2026-06-01). Read-only sparse clone used for this survey: session scratchpad `sd3/`. Our side:
`SWGEmu-Solo/MMOCoreORB` at `6f37f52db0`. Paths below are relative to `MMOCoreORB/bin/scripts/` unless they say `src/`.

Goal 1 in `GOALS.md`. Fills the gaps in `JTL-GAPS.md` §2: Vortex, Crimson Phoenix (Rebel), Smuggler Alliance
(neutral), Inquisition, Black Epsilon, Storm (Imperial, so Imperials get a pilot path), and RSF tier 4.

## 1. What the survey found

1. **The squadrons cannot be ported alone.** Stardust wrote them over Aug-Sep 2026 together with 47 commits to the
   shared quest base classes (`screenplays/space/Space*.lua`) and `utils/space_helpers.lua`. The squadron files use
   fields and behaviour that only exist in Stardust's base classes (space battle, survival, inspect, rescue, delivery
   each changed by 100-850 lines). So the shared layer comes first (phase 0 below). This is the same layer the
   planned "shared quest-code fixes" session would touch; no such session is running, so this plan includes it.
2. **Our base layer is pristine.** None of the files phase 0 replaces has a Solo edit (our last commits to them are
   upstream, Jan-Mar 2026, and they match Stardust's fork point). Replacing them wholesale loses nothing of ours.
   One unrelated uncommitted edit sits in `src/.../ship/events/InsertPilotIntoShipTask.h` (another session); this
   port does not touch it.
3. **Every trainer NPC already spawns in our world** (stock city/POI screenplays): Akal Colzet (Bestine), Alozen and
   Barlow (Yavin 4 Imperial base), Kilnstrider (Endor research outpost), Barn Sinkko (Kaadara), Hakassha Sireen
   (Talus Imperial outpost), Nial Declann (Theed), V3-FX (Moenia), Da'la Socuna (Mos Espa), Eker (Yavin 4 labor
   outpost), Arnecio Ulvaw'op (Dathomir science outpost), Dravis and Talon Karrde (Mos Eisley cantina), Beissa
   (Jabba's palace), Nirame Sakute (Dathomir trade outpost), Willham Burke (Doaba Guerfel), Fa'Zoll and Ja'ce Yiaso
   (Emperor's Retreat). Their mobile templates only need `CONVERSABLE` and a `conversationTemplate`
   (Stardust's diff of each is exactly those two lines). Exceptions with no spawn in our world: Captain Denner
   (Storm tier 3 giver, has a mobile template only) and the new liaisons (`eker_liaison`, `aqzow_liaison`); find
   where Stardust places them during the build.
4. **Client data is in place.** All 1,847 conversation string keys the new convos use exist in our client's STFs.
   All 74 item reward templates exist server-side. The Imperial starter ship (`grantStarterShip(p, "imperial")`,
   prototype TIE) is already in our C++. Squadron constants are already bound to Lua. The only Lua method the new
   scripts call that I could not find in `src/` is `WaypointObject:setQuestDetails`, which the IDL generator binds
   (`WaypointObject.idl:128`).
5. **33 reachable quest legs use quest IDs our client does not have** (plus 1 RSF duty). Storm, Black Epsilon and
   Smuggler are clean: Stardust rebuilt them from client quest data. Vortex (16), Crimson Phoenix (10) and
   Inquisition (7) still have legs whose `type/name` pair has no `string/en/spacequest/<type>/<name>.stf`; usually
   the client has the same name under another type (e.g. ours: `inspect/naboo_imperial_tier2_1`; Stardust:
   `destroy_surpriseattack/naboo_imperial_tier2_1`), and Vortex tier 2 duties (`naboo_rebel_tier2_*duty`) don't exist
   at all. Effect in game: the journal entry shows no title/description; the server side still runs. List:
   scratchpad `reach.txt`; see §4 for options.
6. **Tier 5 (master) runs through Kessel.** `KesselMasterEncounterScreenplay.lua` (in our `space_light1`) defines
   `destroy_master_{imperial,rebel}_{1,2}`; the master trainers are Nial Declann (Imperial) and Willham Burke (Rebel).
   Client strings and quest tables for these are in our client. It leans on two small Stardust C++ changes: kill
   credit for a corvette goes to everyone who damaged a subsystem, and disabled escorts self-destruct
   (`destroyDisabledOverrideMs`, `ShipAiAgent::scheduleDestroyDisabled`). Without them it still runs, but the escorts
   linger and only the last hitter gets the kill.

## 2. Timeline edits (14 BBY) to keep out

Stardust changed 83 of the 322 stock ship templates the squadrons spawn. We **keep ours** for all of them; the plan
ports only 12 of the 13 templates we lack. What that excludes, and the one fix needed in the new files:

| Stardust change | Count | Our choice |
|---|---|---|
| B-wing chassis -> ARC-170 (`reb_bwing_tier1..4`, `tatooine_tier3_2_inspect_bwing`) | 5 | keep B-wing (ours) |
| X-wing chassis -> Z-95 (rebel, RSF aces, pirates, Nym, Valarian) | 17 | keep X-wing (ours) |
| Faction swaps (`viopa_mission_1/3_shuttle` Imperial -> pirate/Black Sun, `tier_3_1_a_spy` Imperial -> Black Sun) | 3 | keep ours; Viopa is Havoc (not this port). Re-check `tier_3_1_a_spy` if a Black Epsilon/Storm leg can't be completed. |
| New `nym_arc170_enforcer_tier3` (used 13x in Black Epsilon tier 3 mission 2) | 1 | don't port; point those slots at `nym_xwing_enforcer_tier3` (also new, X-wing chassis, same tier/loot). Our server has no `arc170_tier3` NPC chassis anyway. |
| Rebel space stations removed, scripted GCW off | - | not in the files this plan ports |

Real fixes in that set that are not timeline: `valarian_gunship_inspect_tier4` loot table tier 1 -> tier 3 (take it).
The squadron screenplays and convos themselves contain no 14 BBY edits (searched for ARC-170, Republic, clone,
Separatist, Venator, Jedi); their dialogue is the client's own STF text.

**Stardust design choices (not timeline, owner decides, §4):** joining an Imperial/Rebel squadron sets your ground
faction to that side, on leave (`SpaceHelpers:synchronizeSquadronFaction`); resigning as a pilot wipes pilot XP and
prestige; C++ blocks teaching `pilot_` skills (`d64c024c3`, not ported); quest acceptance/victory music.

## 3. Files to port

Counts: roughly 110 files (18 base classes, space_helpers, 2 include lists, 10 squadron files, ~30 convo templates and handlers, ~18 mobiles, 12 ship templates + serverobjects, 10 patrol point files, tier 5 files); ~3 MB of Lua. Phases 0-2 are Lua only **as planned, but not yet proven**: Stardust made
several C++ changes in the same commits as base-class Lua edits, and I have not checked whether the ported Lua
depends on them. To read before building: `f08071e16` (DirectorManager crash fix committed with a SpaceRescue
change), `fdee96b20` (subsystem damage, with a SpaceDelivery change), `c400f1e32` (space damage application),
`449f547c5` (stale XP award), `e90ea0867` (corvette victory). If any is needed, phase 0 needs a C++ build.

Unverified assumption: on the 33 legs with no client strings (§1.5), I expect the server-side mission still runs
and only the journal text is blank. Not tested.

### Phase 0: shared quest layer (affects CorSec/RSF/Havoc too)
- `screenplays/space/Space*.lua`: the 18 base classes we have, replaced with Stardust HEAD. This also brings the
  stock-bug fixes already confirmed in our checkout (`adc07a169` nil global and unread fields, `a91f4fec4` duty
  credits, `8b173633f` reset after failure, `310b91ac4` duty ends on zone exit). Not ported:
  `SpaceConvoyScreenplay.lua`, `SpaceMiningDestroyScreenplay.lua` (Kashyyyk/Kessel mining only).
- `utils/space_helpers.lua` (421 changed lines): take it, minus Kashyyyk station-duty branches. It calls
  (Correction 2026-12-10: `reportToDeclann` is a quest-status key, not a function, so nothing needs guarding.)
- `screenplays/space/screenplays.lua` and `mobile/conversations/space/space_conversations.lua`: hand-merge, adding
  only the includes for files this plan ports, in Stardust's order (Black Epsilon mission file after the main one;
  Storm tier 3/4 after Storm).

### Phase 1: squadrons and trainers (tiers 1-4)
- Squadrons (`screenplays/space/squadrons/`): `StormSquadronScreenplay`, `StormSquadronTier3Screenplay` (new),
  `StormSquadronTier4Screenplay` (new), `BlackEpsilonSquadronScreenplay`, `BlackEpsilonSquadronMissionScreenplay`
  (new; deliberately redefines 19 Black Epsilon quests, so load order matters), `InquisitionSquadronScreenplay`,
  `VortexSquadronScreenplay`, `CrimsonPhoenixSquadronScreenplay`, `SmugglerSquadronScreenplay`,
  `RsfSquadronScreenplay` (47 -> 83 KB, tier 4).
- Convo templates (`mobile/conversations/space/`), all new: `imperial/storm_squadron/{akal_colzet,alozen,kilnstrider}`,
  `imperial/black_epsilon_squadron/hakassha_sireen`, `imperial/inquisition_squadron/{barn_sinkko,barlow_inquisition}`,
  `rebel/vortex_squadron/v3_fx`, `rebel/crimson_phoenix_squadron/{da_la_socuna,eker_liaison}`,
  `neutral/smuggler_squadron/{dravis,beissa,talon_karrde_pilot}`; changed: `neutral/rsf_squadron/{dinge,kaydine,dulios}`.
- Convo handlers (`screenplays/space/conversations/`): the matching `*ConvoHandler.lua` for each of the above, plus
  RSF `dinge/kaydine/duliosConvoHandler`.
- Trainer mobiles (`mobile/space/`): add `CONVERSABLE` + `conversationTemplate` to akal_colzet, alozen, denner
  (+ a spawn), kilnstrider, barn_sinkko, barlow, fa_zoll, jace_yiaso, hakassha_sireen, v3_fx, da_la_socuna, eker, arnecio_ulvaw_op,
  dravis, beissa, talon_karrde, nirame_sakute; new `eker_liaison.lua` (+ `serverobjects.lua` line, + a spawn).
  Check Ja'ce Yiaso and Fa'Zoll still behave in Emperor's Retreat once they talk.
- Ship templates (`ship_mobile/ships/`), new: `blacksun_emissary_tier4`, `blacksun_ywing_bomber_tier3`,
  `dathomir_prison_shuttle_tier5`, `imp_huttsmuggler_tier4`, `inquisition_traitor_lambda_tier3`,
  `inquisition_traitor_tie_interceptor_tier3`, `nym_smuggler_transport_tier3`, `nym_xwing_enforcer_tier3`,
  `smuggler_imperial_patrol_fighter_tier2`, `smuggler_imperial_patrol_interceptor_tier3`,
  `valarian_weapons_freighter_tier3`, `vortex_mission_3_transport` (12; all chassis, pilot templates and loot tables
  already exist in ours) + `serverobjects.lua` lines. Plus the `valarian_gunship_inspect_tier4` loot fix.
- Patrol points (`ship_mobile/patrol_points/`): the named points (970 once counted, see §6) Stardust registered for these quests (its own
  source tags: Storm 75, Vortex 68, Black Epsilon 64, Crimson Phoenix 64, Smuggler 60, Inquisition 58, CorSec 8,
  RSF 5; skip the 9 Kashyyyk/Kessel ones) in our 9 zone files (corellia, dantooine, dathomir, endor, heavy1, lok, naboo, tatooine, yavin4), and a `space_light1.lua`
  with only the 4 Storm points (Stardust's version is mostly Kessel content).

### Phase 2: fix the 33 missing quest IDs (Vortex, Crimson Phoenix, Inquisition)
Remap each leg to the client's own `type/name` for that slot (the client's `datatables/questlist|questtask/spacequest`
say what each leg is). Where the type changes, the leg's mission data changes with it. Estimate: a day of careful work.

### Phase 3 (optional): tier 5 master missions
`KesselMasterEncounterScreenplay.lua`, Nial Declann and Willham Burke convos/handlers, and the two C++ pieces from
`d64c024c3` (corvette subsystem kill credit, disabled-escort self-destruct; not its `pilot_` teaching block) and
`e90ea0867` (corvette victory condition). Needs a C++ build.

### Not ported
Kashyyyk, Coruscant, Ord Mantell, Kessel duty, space stations/jump stations, clone relics, CPG patrols; CorSec and
Havoc squadron/convo changes (separate task: the remaining fixes listed in `Reference Library/digests/stardust-3.md`).

## 4. Decisions for the owner

1. **Scope of phase 0.** Replace all 18 base classes with Stardust's (recommended: the squadrons were written against
   them, and CorSec/RSF/Havoc get the stock-bug fixes too), or cherry-pick only what the new squadrons need (smaller,
   but untested combination).
2. **Ground faction on joining.** Keep Stardust's sync (joining an Imperial squadron makes you Imperial on leave;
   Rebel likewise; neutral squadrons change nothing), or keep ground faction untouched. Recommended: keep the sync.
3. **Resign wipes pilot XP and prestige.** Recommended: leave it out (stock Core3 keeps XP).
4. **The 33 unknown quest IDs.** Remap now as phase 2 (recommended), or ship phases 0-1 first with blank journal
   text on those legs and remap after.
5. **Tier 5 master missions** now (C++ build) or later.

**Owner's answers (2026-12-10):** 1 all 18 base classes; 2 keep the faction sync; 3 leave the XP wipe out;
4 remap the 33 quest IDs now; 5 include tier 5 now (C++ changes + a sandbox build).

## 5. How it gets tested (sandbox first, no live deploy without OK)

- Port into the Windows checkout, then a sandbox server (`swg backup sandbox`, Core3 on 454xx), sync scripts there.
  Starting/stopping the sandbox needs no OK; the live server is untouched until the owner says so.
- Load check: `swg server log --problems` on the sandbox shows no Lua errors from the new files.
- New scenarios `DevKit/scenarios/jtl/new-pilot-{storm,black-epsilon,inquisition,vortex,crimson-phoenix,smuggler}.json`
  (made with `gen_new_pilot.py`, same shape as the existing three): sign up with the tier 1 trainer, novice box,
  first quest received; Imperial ones also check the prototype TIE starter ship and the ground faction choice.
- Regressions on the same sandbox: `new-pilot-corsec`, `new-pilot-rsf`, `new-pilot-havoc`, `corsec-patrol-1`,
  `launch-fly-land`, `hyperspace-interrupted`, `smoke`.
- RSF tier 4: a sign-up-for-tier-4 scenario with Dulios once a tester can be given tier 3 completion.
- Then report pass counts in `GOALS.md` and ask before `swg server sync` to live.

## 6. Build progress (2026-12-10)

Everything below is in the Windows checkout, uncommitted. Nothing is on the live server.

**Phase 0.** All 18 base classes and `utils/space_helpers.lua` are Stardust HEAD. The resign XP/prestige wipe is cut
out (owner's choice 3); the faction sync stays (choice 2).

**Phase 1.** Done as listed in §3, with these changes:
- Patrol points: 970 new named points in 9 zone files, in a block marked `-- Solo:` at the end of each file (corellia 62,
  dantooine 102, dathomir 72, endor 187, heavy1 100, lok 188, naboo 48, tatooine 56, yavin4 155). Kashyyyk/Kessel
  ones skipped. Stardust had moved 30 points we already had (Smuggler, Inquisition, Vortex legs): these now use
  Stardust's coordinates. One (`corellia_privateer_tier4_leg_3_space_battle_two`, CorSec) keeps ours. No light1 file
  change was needed: Storm uses no light1 point, and the Kessel encounter uses raw coordinates.
- Black Epsilon's `nym_arc170_enforcer_tier3` (ARC-170, a timeline edit) is replaced by `nym_xwing_enforcer_tier3`.
- Denner (Storm tier 3) gets Stardust's spawn in the Yavin 4 Imperial base (cell 8735520).
- The liaisons are not ported. Eker and Ufwol already spawn in our world: Eker at the Yavin 4 Labor Outpost, Ufwol at
  the Rori Rebel Outpost (Stardust moved both to its own Hidden Rebel Base). The Crimson Phoenix "next trainer" and
  Ufwol waypoints now point at those stock places.

**Phase 2.** The real gap was smaller than §1.5 said. After following the side-quest chains from what each trainer
actually starts, and Black Epsilon's alias table (its mission file already maps its legs onto client IDs), 12
reachable legs looked like they lacked client text. 4 of them are Black Epsilon legs whose globals the mission
file re-points (by alias) at quests the client has, so they needed nothing. The other 8 are fixed as follows.
Not verified: my reachability script also flagged two Black Epsilon chain links as broken
(`assassinate_corellia_imperial_17` and `patrol_corellia_imperial_15`); I think that is the script misreading the
`chain()` calls, but I have not checked it, and the sandbox run should show it. Also, 18 Stardust survival legs give
`survivalPoint` as a `zone:name` string, which the survival class cannot read, so those fights start where the
player is instead of at a waypoint (Stardust behaves the same way; left as is).
- Vortex tier 2 duties use the client's own Vortex duty quests: destroy `vortex_mission_6`, escort `vortex_mission_5`,
  recovery `vortex_mission_7`. The quests still run in Lok; the client journal says Dantooine system.
- Inquisition tier 2 mission 1: the side quest is removed (the client has no `destroy_surpriseattack` for it).
- Inquisition tier 2 mission 2: escort → survival (client: "Intercept the Enemy Signal", Dantooine).
- Inquisition tier 3 mission 2: the chain is now inspect → survival `_a` (transmit logs, Yavin) → delivery `_b`
  (transport documents, Yavin) → recovery `_c` (capture Doctor Shinss, Dathomir, `shinss_escape_shuttle_tier3`),
  as in the client. Stardust had delivery → survival → escort. 6 new Dathomir points (`inquisition_t3_2c_*`).
  The positions, ships and timings for these retyped legs are my choices, not client data, and are untested in flight.

**Phase 3.** `KesselMasterEncounterScreenplay.lua` plus three C++ changes: `ShipManager::notifyDestruction` credits
the quest owner for the Kessel master corvette (e90ea0867); `ShipAiAgent::scheduleDestroyDisabled` takes an override
delay from shared memory (d64c024c3); `DirectorManager::spawnShipAgent` checks its argument types (f08071e16).

**Test build.** A sandbox build `/opt/swgemu-build/squadrons` (live source plus only these three C++ files; live
equals git HEAD for all three) and a sandbox `squadrons` restored from backup
`20261210-184648-before-squadron-sandbox`. Only the 119 script files of this port (118 plus the V3-FX spawn fix in §7) were copied over its scripts.
Scenarios: `DevKit/scenarios/jtl/new-pilot-{storm,black-epsilon,inquisition,vortex,crimson-phoenix,smuggler}.json`
(added to `gen_new_pilot.py`; the four existing scenarios it writes came out byte-identical).


## 7. Sandbox test results (2026-12-10, sandbox `squadrons`, as claude/Testclaude)

| Scenario | Result |
|---|---|
| `jtl/new-pilot-storm`, `-black-epsilon`, `-inquisition`, `-crimson-phoenix`, `-smuggler` | pass 7/7 each: recruit, novice box, first patrol quest received |
| `jtl/new-pilot-vortex` | pass 7/7 after a spawn fix (below); failed 1/7 before it |
| `jtl/rsf-tier4` (new; tier 4 RSF pilot set by `/script`, Diness Imler in Theed) | pass 4/4: tier 4 briefing, escort `naboo_privateer_tier4_1a` received |
| regressions `new-pilot-corsec`, `new-pilot-rsf`, `new-pilot-havoc`, `launch-fly-land`, `hyperspace-interrupted`, `smoke` | pass |
| `corsec-patrol-1` | 21/22 three times. The failing step is "attacker 1 shot down by our guns"; it fails the same way with the live versions of every ported script, and failed on 12-07 before the port (GOALS.md: Testclaude's Z-95 has no working gun). The quest, surprise attack and reward all pass. |

Load: no Lua errors at boot or during the runs; 902 global screenplays start (live: 548), the extra ones are the
ported quests. The only startup errors (unknown CRC, player corpse) come from the simulated bazaar and are not ours.

Fix found by the tests: V3-FX (Vortex) spawned at z 6.1 in `screenplays/cities/naboo_moenia.lua`, about 9 m under
the ground (15), so the line-of-sight check refused the conversation. Raised to 15.0. Kiizete next to him has the
same z 6.1 (not changed: not part of this port).

Not tested: flying any new squadron mission (the gun problem above means combat tests should run as kit), tier 2-4
chains, the retyped Inquisition legs, tier 5 Kessel and the three C++ changes in action (only that they build and the
server runs).

## 8. Live deploy (2026-12-10, owner's OK)

- Backup first: `20261210-193303-before-squadron-deploy` (verify OK). The kit also kept the replaced live files in
  `/opt/swgemu-solo/backups/devkit/20261210-193315` (scripts) and `.../20261210-193316` (src).
- Before syncing: live matched git HEAD for all 81 tracked files of the port, the other 41 were new; the diffs of the
  shared files (`screenplays.lua`, `space_conversations.lua`, both `serverobjects.lua`, patrol points, `naboo_moenia`,
  `yavin4_imperial_base`, the 3 C++ files) hold only this port's changes. Line endings in the 9 patrol files and the
  Dulios handler were normalised to CRLF (a stray CR/LF at each insertion point).
- Synced only those files (`swg server sync scripts` 119, `swg server sync src` 3), `swg server build` (22 s), restart.
  902 screenplays start, 864 started, as on the sandbox; no Lua problems in the log.
- On live as claude: `new-pilot-{storm,black-epsilon,inquisition,vortex,crimson-phoenix,smuggler}` 7/7 each,
  `rsf-tier4` 4/4, `new-pilot-corsec/rsf/havoc`, `launch-fly-land`, `smoke` pass.
- Rollback (owner's call): copy the two devkit backup folders back over the live source, delete the 41 new files, rebuild and restart. The database backup above is only needed if game data must go back too.

## 9. First patrols flown (2026-12-10, as kit)

New scenarios `jtl/<squadron>-patrol-1` (from `DevKit/scenarios/jtl/gen_new_pilot.py`): sign up, launch the builder's
quick-launch ship (no certification needed, so any faction can fly it), fly the nav points, fight the surprise attack
(guns first, `/kill` for any left), land and report to the trainer for the reward.

| Squadron | Live result |
|---|---|
| Storm, Black Epsilon, Vortex, Crimson Phoenix | pass (18/18, BE 19/19); kit's guns shot down attacker 1 every time |
| Inquisition | 17/18: patrol, attack and reward pass; the guns check fails because the rogue droid fighter pulls away from the tester's chase (171 m to 284 m) and survives 160 shots. Seen in 3 runs. |
| Smuggler | 17/18 on live: no reward. **Port bug, fixed in the checkout, not on live yet**: Dravis's handler (from Stardust) sent any member whose ground faction was not neutral back to the recruitment screen before the reward checks, so Rebel or Imperial smugglers could never be paid. The faction sync only covers Imperial and Rebel squadrons. Branch dropped; with the fix, 18/18 on sandbox `squadrons`, then synced to live (owner OK, 21:06, restart) and 18/18 on live. |

Black Epsilon: the mission file (loaded after `BlackEpsilonSquadronScreenplay.lua`, so its definitions win) starts the
surprise attack after the whole patrol (nav point 3), not after nav point 2 like the others. Working as written.

Test-kit fixes found on the way (generator only): `restore()` now grants pilot boxes back with `target: self`; quest
flag removals are spaced 1 s apart (sent back to back, the server answered only the first three `/script` calls);
the reset also clears `<quest>_2:attempted`; the route stands off 800 m before nav point 1 (a relaunch can start
inside its sphere, which never counts as arriving); attackers are found by name per squadron. The first runs used a
looser filter and shot down 2 Heavy Freighters (Storm run) and 2 RSF patrol ships (a Vortex run) on live; ambient
traffic respawns.

## 10. Second assignments and CorSec trainer handoffs (2026-12-12, Testcodex)

The seven `jtl/<squadron>-destroy-2` scenarios start at recruitment. They fly the first patrol, collect 100 credits,
take the next assignment from the trainer and launch again. Crimson Phoenix's second assignment is numbered 3 in the
journal. After checking the number of waypoints, the scenario requests one eligible NPC at a time with the GM
command. It checks the ship's destruction, three successive remaining counts, the win message on kill four and
the trainer's 200-credit payment. The latest version also checks each ship ID for hits and stops requesting targets
if the preceding kill did not count. Cleanup uses only the selected ID. The pilot is invulnerable.

**Scope.** The scripted encounters test mission credit and rewards. Finding enough naturally spawned targets and
surviving combat still need player-style flights. These tests clear quest state and change pilot skills, faction,
credits and space XP. Use a dedicated GM tester only. The generated JSON runs directly through DevKit.
Regeneration uses `gen_destroy.py` and `gen_corsec_tiers.py` alongside the shared `gen_new_pilot.py` in
`DevKit/scenarios/jtl`. Run those two generators from the DevKit checkout with Python.

### Server changes in the checkout

- `9a4416b486` moved 15 destination markers to eligible ship spawn locations in Black Epsilon, Crimson Phoenix,
  Inquisition, Smuggler and Vortex. The eligible ship lists and spawn rates are unchanged. The Lua check went from
  15 mismatches to 24/24 matching locations, including the Black Epsilon mission override.
- `29294f0853` records the chosen referral and adds its waypoint when an eligible CorSec graduate finishes
  Turoldine's conversation. The pilot can change sides until accepting a master quest. The reset clears both flags.
  The regression test covers eligibility, repeat replies, switching, active and completed missions and reset.

Run the isolated checks from the server checkout with Lua 5.3.

```sh
lua docs/jtl/tests/destroy-waypoints.lua
lua docs/jtl/tests/corsec-master-referral.lua
```

### Verification

The `codex-jtl` sandbox used a separate restore of the 09:00 backup with the seven edited Lua scripts.
Live runs used the installed version. Times below identify the local folders in `DevKit/state/tests/20261212-*`.
Each count applies to the version run at that time.

On live, `jtl/corsec-patrol-1` passed 23/23 at 08:58:02, `jtl/inquisition-patrol-1` passed 18/18 at 09:00:37
and `jtl/storm-patrol-1` passed 19/19 at 09:04:23. The closer chase let the Z-95 shoot down all three rogue
droids in the Inquisition run. The CorSec and Inquisition logs also show the 100-credit payment.

| Linked scenario | Where | Result |
|---|---|---|
| `jtl/corsec-destroy-2` | Live 09:35:09 | passed 45/45 |
| `jtl/storm-destroy-2` | Live 09:41:13 | passed 41/41 |
| `jtl/inquisition-destroy-2` | Sandbox 09:41:47 | passed 41/41 |
| `jtl/smuggler-destroy-2` | Live 09:21:24 | passed 37/37 via a byte-identical copy in `state/codex-smuggler-second.json` |
| `jtl/black-epsilon-destroy-2` | Sandbox 09:25:11 | passed 40/40, including the first starships training |
| `jtl/crimson-phoenix-destroy-2` | Sandbox 09:32:34 | passed 41/41 |
| `jtl/vortex-destroy-2` | Sandbox 09:37:01 | passed 41/41 |

The first Vortex and Smuggler flights on live failed 31/35 and 31/36 when the client missed new ships.
Separate cleanup checks confirmed removal by ID (8/8 and 6/6). The new lookup uses the template and time of
creation. Smuggler and Black Epsilon ran before the additional per-ship hit checks. Their logs show hits for
all eight ships. Across all seven passing runs, each of the 28 targets took gun hits, no `/kill` command ran,
and the server reported both payments. DevKit commit `f874aac` includes the generated scenarios and offline tests.

A restart interrupted the first live Crimson Phoenix run at 12/13 and Black Epsilon could not
log in. The sandbox's first ground login timed out. Its first Crimson Phoenix run earned both payments but
failed 37/38 on the initial ship lookup.

A Vortex staging experiment failed 6/14 because the installed build lacked `/script journal`. The later
live Vortex run failed 10/29 on a pilot still holding neutral prerequisites. Removing all four skill lines
of each tier before starting on the next lower tier fixed the reset. Explicit setup and teardown checks now
cover skills granted as prerequisites by the GM command.

The trainer checks stage the corresponding skill and journal prerequisites. Tiers two through four stop on receiving
the first mission. For tier five, `completeQuest` stages the final tier-four journal entry. Both referral flags
must be empty before Turoldine's dialogue. The selected flag must then be set and the receiving trainer must issue
the corresponding Kessel quest. Full mission chains at these tiers remain open.

| CorSec scenario | Where | Result | Quest received |
|---|---|---|---|
| `jtl/corsec-tier2` | Live 09:25:55 and 09:46:06 | passed 5/5, then 15/15 with skill checks | `corellia_privateer_13a` |
| `jtl/corsec-tier3` | Live 09:29:05 and 09:47:02 | failed 8/10, passed 10/10 after pacing replies and 26/26 with skill checks | `corellia_privateer_tier3_1` |
| `jtl/corsec-tier4` | Live 09:27:50 and 09:40:05 | passed 9/9, then 35/35 with skill checks | `corellia_privateer_tier4_1a` |
| `jtl/corsec-tier5-burke` | Sandbox 09:29:24 | passed 18/18 | `master_rebel_1` |
| `jtl/corsec-tier5-declann` | Sandbox 09:30:54 | passed 20/20 | `master_imperial_1` |

**Cleanup.** At 09:48:03 the live tester reset passed 5/5 after spacing out commands (initially failed 4/5).
All three pilot novice skills were absent, squadron and tier were zero, and the tester was left vulnerable on
Tatooine. Quest history, credits, faction and XP are test data. Checksums matched the original seven files
on live and the two fixes in the sandbox. The temporary sandbox was stopped and removed.

## 11. Third assignments and natural targets

2026-12-12, Testcodex. Sandbox `codex-jtl` was restored from `20261212-095559-jtl-natural`.
Live checks exercised the installed server. The script and C++ changes below remain local.

### Trainer checks

DevKit `7319a1b` stages the prior reward, journal and skill prerequisites on a disposable GM, then
requires a new quest from the actual trainer. These checks cover entry to assignment three.

| Scenario | Server | Start | Result |
|---|---|---|---|
| `jtl/corsec-assignment-3` | Sandbox | 10:00:32 | passed 8/8 |
| `jtl/rsf-assignment-3` | Sandbox | 10:01:33 | passed 7/7 |
| `jtl/havoc-assignment-3` | Sandbox | 10:02:34 | passed 12/12 |
| `jtl/smuggler-assignment-3` | Live | 10:00:50 | passed 7/7 |
| `jtl/black-epsilon-assignment-3` | Live | 10:01:51 | passed 11/11 |
| `jtl/storm-assignment-3` | Live | 10:04:48 | passed 10/10 |
| `jtl/vortex-assignment-3` | Live | 10:05:58 | passed 10/10 |
| `jtl/inquisition-assignment-3` | Live | 10:07:25 | passed 10/10 |
| `jtl/crimson-phoenix-assignment-3` | Live | 10:08:29 | passed 10/10 |
| `jtl/rsf-escort-3` | Live | 10:09:33 | passed 24/24 |

The first Storm attempt disconnected after three matches during another login. Inquisition and
Crimson Phoenix had incomplete logs during a runner edit. All three passed on rerun. The separate
RSF escort flight went through the rendezvous, freighter escort and 500-credit reward after staged
prerequisites. Live cleanup returned Testcodex to Tatooine and disabled invulnerability. These tests
change GM skills, quests, faction, XP and credits. Old mission objects can remain in the datapad.

**Havoc tier four.** Server `c80392414c`, DevKit `e9591f5`. At 10:20:56, `jtl/havoc-tier4-arkon` passed
32/32 in the sandbox. With tier-three skills staged, the intercept alone failed to qualify the pilot.
After staging the final defence, Aqzow advanced the tier, Arkon issued the Dathomir mission and he
refused a duplicate. Eleven reset IDs were corrected. [The Lua test](tests/havoc-arkon.lua) checks all
23 reset IDs, retries, the 300-second timer, both outcomes and a single reward per route. The 1,500 m
defence radius follows Vortex. See section 12 for the later battles, training, duties and master referral.

### Ambient traffic

The seven destroy missions have 24 waypoints. `9a4416b486` aligned 15 of them with the intended targets.
`948e0b7761` points Inquisition pilots to Rebel X-wing cadets for assignment two, keeping rogue droids
in the opening patrol. Smuggler accepts four more local Black Sun variants. Vortex and Crimson Phoenix
credit local TIE variants. [The Lua regression](tests/destroy-waypoints.lua) checks all 24 spawn tables
and calls the actual kill observer with qualifying and unrelated ships for the four corrected missions.

On the first sandbox boot, the flight scripts used the proposed coordinates and the installed spawners.
The travel checks and eligible sightings answer different questions. Python matched ship IDs from those
flights against the updated target lists. Each sighting needed a server position within 50 m for the
player ship, a moving NPC within 1 km at arrival and an exact AI template match. This is a short sample
at each waypoint. Only a separate combat flight can establish kill credit and payment.

| Scenario | Start | Travel | Markers with eligible ships |
|---|---|---|---|
| `jtl/survey-corellia` | 10:03:44 | passed 12/12 | 8/8 |
| `jtl/survey-tatooine` | 10:07:44 | passed 14/14 | 10/10 after including two Marauders in the original trace at `blacksun_threat_2` |
| `jtl/survey-naboo` | 10:11:52 | passed 10/10 | 5/6, including three cadets at each of the three Inquisition markers |

The empty Vortex point `naboo_imperial_2` had a 60-second minimum and 14-second maximum delay.
`ae2bbcc9b2` uses 60–120 seconds like adjacent patrols and checks for reversed delays at all 24 points.
The first survey also found seven reversed timers outside these missions. The values below are the
original minimum and maximum delays in seconds. Section 12 records their corrections.

| Zone | Spawn names and configured delays |
|---|---|
| Corellia | `corellia_guard_1` 60/14 |
| Lok | `lok_base_guard_1` 60/20, `corsair_nebula_4` 60/18, `nym_mining_freighters_1` 60/40 |
| Tatooine | `imperial_pirate_patrol_1` 120/90 |
| Yavin 4 | `rebel_gun_boat_1` 3600/240, `tier3_vylukh_rally_alpha` 60/18 |

**Second sandbox boot.** With the revised quest and spawner scripts, DevKit `f87a8cf`
`jtl/survey-naboo-vortex-2` passed 5/5 at 10:27:54. Three qualifying TIE fighters were inside 1 km,
the closest 244.1 m away. The combined result is 24/24 markers with at least one eligible sighting
across the first survey and the one-point retest.

At 10:22:21 `jtl/inquisition-natural-2` passed 45/45. The invulnerable tester signed up, flew both
patrol markers, shot down three rogue droids and collected 100 credits. On the second launch all
four destroyed ships matched `reb_xwing_cadet_tier1` in the sandbox spawner log. One came from
`rebel_cadet_1`, one from `rebel_cadet_2` and two from `rebel_cadet_3`. The log recorded 11, 8, 8
and 12 hits respectively. The journal counted down from three remaining to completion, and the
trainer paid 200 credits. No GM target creation, forced kills or journal advancement ran. This proves
natural combat and both payments for Inquisition. Section 12 covers the other six flights.
Test invulnerability leaves difficulty and survivability unmeasured.

**Reproducing a survey.** From the server checkout run
`JTL_EXPORT_ROUTES=1 lua5.3 docs/jtl/tests/destroy-waypoints.lua > routes.tsv`.
From DevKit run `python scenarios/jtl/gen_survey.py <path-to-routes.tsv>`. Only in a disposable
sandbox copy of `space_spawner.lua`, log the following values immediately after setting the
spawner index. Use `leadShipID` and `leadShipName` for a squadron leader.

```lua
print("JTL_SAMPLE " .. self.spaceZone .. " " .. agentID .. " " .. shipName .. " " .. spawnTable.spawnName)
```

Leave all spawn delays enabled. After startup allow time for normal population. Run
`swg test run jtl/survey-naboo --as codex --sandbox codex-jtl` or the other routes above.
Save the JTL_SAMPLE lines from that boot's core3 log before restarting. Run
`python scenarios/jtl/survey_report.py <trace> <run-directory> [more-run-directories]`
with the same boot and route revision. A trace has no session metadata. Keep each boot separate.

### Terminal repair and pilot abilities

Server `735f9dddfb` limits a slot repair to its own HP and armor. Chassis requests accept 112 and -1.
Omitting the slot retains whole-ship repair. Pricing uses one credit per whole point of missing health,
rounded down after combining armor and HP. Seven standalone C++ tests with a simulated ship passed.
Clang 19 syntax checks passed for the command registration unit and test.

On 2026-12-12 at 16:19:22 Eastern, Testcodex passed `jtl/slot-billing` 16/16 in `codex-power`
with DevKit `7170f7f`. A private Core3 build wrapped the repair handler for damage setup and
state reads. Ordinary requests used the original command. With God mode off, an empty wallet
blocked the purchase and left all damage intact. A malformed slot also left the ship unchanged.

| Request | Debit | Remaining reactor / engine / chassis damage |
|---|---|---|
| Reactor 0 | 17 | 0 / 37 / 11 |
| Reactor 0 again | 0 | 0 / 37 / 11 |
| Chassis 112 | 11 | 0 / 37 / 0 |
| Engine 1 | 37 | 0 / 0 / 0 |

The wallet lost 65 credits and the client received all three payment messages. A graphical
terminal check remains open. See the [Pump Reactor flight report](PILOT-ABILITIES.md#pump-reactor)
and [flight rules](PILOT-ABILITIES.md#flight-rules) for all 22 local pilot specials.

## 12. Patrol timers and pilot progression

2026-12-12, Testcodex on disposable copies of `20261212-095559-jtl-natural`. All changes are local.
The flight clients use GM invulnerability. These tests do not measure how hard it is to stay alive.

### Patrol timers

Server `6409a12b71` kept all seven minima. For the maxima, the closest equivalents were other guard
and nebula patrols, `tier3_vylukh_rally_bravo`, `valarian_hutt_attack_1` and Naboo's Imperial gunboat.
The third column shows the delay selected by the actual scheduler in `codex-jtl` before multiplying
by the formation number. All times are in seconds after initial zone population begins.

| Patrol | Corrected range | Sample delay | Observation |
|---|---|---|---|
| Corellia guard 1 | 60–120 | 63 | Spawned |
| Lok base guard 1 | 60–120 | 94 | Spawned |
| Corsair nebula 4 | 60–120 | 99 | Spawned |
| Nym mining freighters 1 | 60–120 | 64 | Spawned |
| Imperial pirate patrol 1 | 120–180 | 140 | Spawned |
| Vylukh rally alpha | 60–120 | 84 | Spawned |
| Rebel gunboat 1 | 3600–4200 | 4153 | Spawned with five escorts |

[The timer regression](tests/spawn-timers.lua) caught the original seven reversals and passed all
811 bounds in ten zones after the change. `c3c2849f98` also calls the production population and
squadron callbacks with a simulated event queue and fake ships. The long-delay event produced one
gunboat and five escorts, with five fixed patrol points per ship. The sandbox kept normal timing.
At 11:47:25 the sandbox log also showed the actual `rebel_gun_boat_1` formation, with a tier-three
gunboat, B-wing, A-wing, X-wing, Y-wing and Z-95. All six had distinct IDs. The trace for these
timers and all seven hunts is in `DevKit/state/jtl-hunt-trace.txt` on the test machine.

### Tier four and master trainers

- Server `7dde85f42a` aligns Smuggler completion and reset with Burke's two Rebel journals, directs
  Inquisition graduates to Declann, and checks existing waypoints before adding directions to either
  trainer. [The seven-squadron regression](tests/squadron-master-referrals.lua) exercises ten terminal
  outcomes, final training replies, both Kessel journal starts, deleted waypoints and repeat visits.
  [CorSec](tests/corsec-master-referral.lua) and [Havoc](tests/havoc-arkon.lua) have separate checks.
  Server `61fd4532cf` also checks final claims for all nine squadrons, including both CorSec routes.
  The tests check one skill, the correct badge symbol, a faction necklace and 25,000 credits, then
  replay the claim. They use stand-ins for engine state and combat results.
- Server `3c9538e24d` connects all four of Arkon's assignments, their alternate outcomes, four duty
  missions and tier-four training to Burke. A terminal objective unlocks one training choice at the
  skill table's price of 1,000,000 space combat XP. The existing story missions award no credits.
  Duty and mastery rewards use their existing handlers. The first defence uses Vortex's 1,500 m range.
  Rescue attackers arrive in two groups during repairs and departure. Rescue duty uses one Rebel transport.
- The local data checks covered 19 journals and 56 tasks on each mount, 43 conversation keys,
  55 coordinates and 35 ship registrations. Lua tests cover both branches of each assignment,
  low XP, pilots who already know the skills, and all 17 journal-first manual aborts. The simulator
  removes the journal before calling the Lua failure handler, as MissionManager does. The cleanup also
  cancels pending pilot and ship callbacks so a retry does not inherit a timer or recovery shuttle.

### Flight evidence

For the destroy assignments, run the sandbox-only `jtl/<squadron>-natural-2` scenarios after the
zone has populated. Export the same boot's spawner trace as described in section 11, then run
`python -m scenarios.jtl.natural_report <trace> <run-directory> [more-run-directories]` from DevKit.
The report checks both payments, distinct target IDs, actual fire, hits, destruction, journal order,
and exact eligible AI templates. Reused names and nearby patrols can make the HUD ambiguous.
These are full patrol and hunt flights. Black Epsilon stages training XP and Crimson Phoenix resets XP
for the trainer conversation. No hunt creates enemy ships, forces a kill or grants a journal completion.

DevKit `19bc2b0`, sandbox `codex-jtl`, 2026-12-12. The six new runs matched 277/277 required
checks and all 24 credited kills. Repeating Inquisition on this same boot brought the total
to 322/322 checks and 28 verified kills. Section 11's earlier Inquisition run used a separate trace.
Every run earned both the 100-credit patrol and 200-credit hunt payments.

| Start (Eastern) | Scenario under `jtl/` | Matched | Targets in order | Hits per target |
|---|---|---|---|---|
| 10:37:56 | `corsec-natural-2` | 49/49 | Black Sun bomber ace, Vehement, two fighters | 13, 10, 7, 8 |
| 10:54:36 | `smuggler-natural-2` | 45/45 | Black Sun Vehement, Marauder, two fighters | 13, 11, 8, 17 |
| 10:59:41 | `black-epsilon-natural-2` | 48/48 | Three Rebel cadets and one regular X-wing | 12, 9, 10, 9 |
| 11:04:18 | `vortex-natural-2` | 45/45 | Four TIE fighters | 8, 10, 10, 7 |
| 11:09:13 | `crimson-phoenix-natural-2` | 45/45 | Four TIE fighters, two Tatooine variants | 10, 8, 8, 11 |
| 11:13:49 | `storm-natural-2` | 45/45 | Four Bestine pirates | 13, 8, 20, 11 |
| 11:33:59 | `inquisition-natural-2` | 45/45 | Four Rebel X-wing cadets | 8, 10, 12, 10 |

At 10:43:38 Smuggler failed two checks after selecting a nearby higher-tier ship. The rerun
filtered by tier and model. At 10:49:25 Storm confirmed 44 checks but lost one step record in
the turn-in. The rerun waited 750 ms before checking the same payment and journal messages.

### Havoc sandbox runs

All Havoc runs below used Testcodex on December 12, DevKit `e7b9cc7`. The sandbox-only
scenarios reset quest state, stage prior skills and move the tester between planets. Use a disposable character and database.

**Training and mastery.** At 11:12:58 on `codex-ace`, `jtl/havoc-tier4-mastery` passed 156/156.
The test staged tier three, subsequent combat results and XP. It checked the incomplete branch
locks, all four Arkon assignments, four duty options at zero XP, each lesson at one million XP,
the referral to Burke and both Kessel assignments. The server awarded Rebel Master Pilot,
25,000 credits and a new ace necklace. A second visit produced no duplicate payment. Revoking
the earned skills at cleanup proved the tester actually had them. The earlier 10:53:55 run on
`codex-wings` confirmed 154 of 156 checks. The rerun paced command replies to avoid losing records.

**Flight setup.** The two battles used an invulnerable tester with a named GM X-wing. The server
bypasses equipment restrictions for this tester. The flights measure journal progress and combat
outcomes. Normal certification, survivability and difficulty still need player testing. At 10:56:47
on `codex-wings` the ship was missing from a newly created device, then a second login at 10:58:35
passed 22/22 checks. A scene change now refreshes the device on creation. At 11:15:53 on `codex-ace`
the returned component failed a display-name check (27 passed, one failed). The revised test requires a
freshly returned object of the exact template and a new server acknowledgement for each reinstall.

On `codex-jtl`, `jtl/havoc-xwing-check` passed 30/30 on a new ship at 11:21:58 and 25/25
reusing it at 11:23:24. Both launched and returned with the same three upgrades. The two full
battle runs used the preceding equipment checks. Their logs include all six installation
acknowledgements, and the actual battle telemetry includes hits on enemy ships.

**Defence.** At 11:13:21 on `codex-wings`, `jtl/havoc-tier4-defence` passed 68/68. After
Aqzow's transfer, Arkon issued the defence, the pilot reached Dathomir and held the waypoint for
five minutes. The server registered five waves, then opened battle A. The allied fleet arrived,
the enemy count fell from nine to zero, the battle journal completed and Arkon rewarded the chain.
The test checks pilot participation and the fleet result. Allies can contribute to kills.

**Rescue.** At 10:41:49 the first `jtl/havoc-tier4-rescue` on `codex-wings` was interrupted
during the battle after 45 confirmed checks. The starter ship dealt little damage. At 10:59:54
the upgraded ship passed 58/62 checks. It defeated five fighters but the Terminator survived,
so there was no victory or reward. The next test allowed a longer pursuit of the last ship with
the ordinary component selection command. The production encounter and enemy stats stayed unchanged.

At 11:19:18 on `codex-ace` the retry passed 62/62. The pilot left the perimeter after the first wave,
received the warning and failed the defence. The server opened battle B, counted down all six ships
and recorded the win. Arkon rewarded the chain. The last ship took two passes and 1,424 shots.
Both battles recorded destruction events for every targeted ship, nine on A and six on B.
The long pursuit on B warrants a balance check with a regular player ship.

### Master trainer results

Testcodex, December 12, DevKit `1d45661` and `e7b9cc7`. The seven new final-lesson tests stage the
prior story reward, eligible terminal journal, earlier skills and XP. The pilot learns the fourth
droid skill from the squadron instructor, accepts the referral and takes both assignments from the
admiral. CorSec starts with four trained lines and uses Turoldine's actual allegiance choice.
Havoc starts earlier as described above. Each test stages the Kessel combat results **after** the
admiral issues the corresponding journal. The tests use an invulnerable or GM character.

| Start (Eastern) | Scenario under `jtl/` | Sandbox | Matched | Admiral | Master skill |
|---|---|---|---|---|---|
| 11:12:58 | `havoc-tier4-mastery` | `codex-ace` | 156/156 | Burke | Rebel |
| 11:27:19 | `smuggler-mastery` | `codex-wings` | 58/58 | Burke | Neutral |
| 11:27:21 | `storm-mastery` | `codex-jtl` | 59/59 | Declann | Imperial |
| 11:28:52 | `inquisition-mastery` | `codex-wings` | 59/59 | Declann | Imperial |
| 11:28:56 | `vortex-mastery` | `codex-jtl` | 57/57 | Burke | Rebel |
| 11:30:35 | `black-epsilon-mastery` | `codex-wings` | 59/59 | Declann | Imperial |
| 11:30:41 | `crimson-phoenix-mastery` | `codex-jtl` | 61/61 | Burke | Rebel |
| 11:32:10 | `rsf-mastery` | `codex-wings` | 56/56 | Declann | Neutral |
| 11:32:18 | `corsec-burke-mastery` | `codex-jtl` | 54/54 | Burke | Neutral |
| 11:35:34 | `corsec-declann-mastery` | `codex-wings` | 57/57 | Declann | Neutral |

The `codex-jtl` boot predates the latest waypoint fixes. Smuggler and Inquisition ran on
`codex-wings` with the updated scripts. The offline tests verify actual waypoint coordinates
and the duplicate check. The client scenarios verify the referrals, journals and rewards.

All ten passing runs matched 676/676 checks combined. The event logs in
`DevKit/state/tests/20261212-<start>-jtl_*/events.jsonl` show one pair of master journals,
one second-journal receipt, one 25,000-credit payment, one learned master skill, the corresponding
skill revocation and a new necklace ID of the admiral's faction on each run.
The first CorSec-Declann attempt at 11:33:41 failed one setup check because the Z-95 inside its
control device was invisible. A fresh login passed the unchanged test. Badge selection was checked
offline with symbolic IDs. The flight client did not inspect the badge list.

**Remaining flight coverage.** Fly Havoc story missions 2–4, the four duty missions and the two
Kessel stages without staging journal results. The trainer runs cover the final lesson or
handoff through the master award. Earlier missions across the nine squadrons still have gaps.

## Connected squadron flights

December 12, 2026, Testcodex in disposable sandboxes. These runs reset the test pilot,
provide a Z-95 and invulnerability, and use ground teleports. The trainers enlisted the
pilot and assigned the missions. The pilot flew to the waypoints, fired on actual
ships, returned to the trainer and collected payment. These scenarios do not create
combat targets, script kills, grant completed quests or set reward flags.

| Start (Eastern) | Sandbox | Scenario | Required matches | Payment |
|---|---|---|---:|---|
| 18:11:37 | codex-patrol | `jtl/rsf-chain-1` | 19/19 | 100 |
| 18:14:11 | codex-patrol | `jtl/havoc-chain-1` | 21/21 | 100 |
| 18:18:32 | codex-flight | `jtl/inquisition-chain-3` | 68/68 | 100, 200, 500 |
| 18:20:56 | codex-routes | `jtl/havoc-chain-2` | 46/46 | 100, 200 |
| 19:00:17 | codex-routes | `jtl/rsf-chain-2` | 48/48 | 100, 200 |

**Inquisition.** The first run found only one cadet. The route now allows up to
three passes if the first circuit is sparse. A second run completed the escort
but stopped at the report prompt, leaving two payment checks unmet. The final run
answered Sinkko, reached the reward screen and received the 500 credits. The pilot
had already earned both earlier rewards, killed four ambient cadets and accepted
the third assignment in the same conversation as the second payout. The third
patrol led to a random rendezvous at point four. The test matched the assigned
freighter ID and verified the owner before firing on attackers. The escort journal
reported a win. The full three-mission run took just under 18 minutes.

**Havoc.** The old second-mission markers were over 6 km from the closest spawn
centres offering eligible fighters. One led directly to a Black Sun spawn. Server
commit `0830a032bf` points all three to existing Imperial patrols with eligible
TIE fighters. Mission criteria, population and rewards are unchanged. The test
made three circuits and earned four credits toward the objective on the third
pass. The targets can move away from the spawn centres.

**RSF.** A generic Black Sun search mistook a passing Marauder for an ambusher.
A later search found an unassigned fighter of the correct model. The pilot now
flies clear of the nearby ambient patrol during the delayed ambush and verifies
each target's mission owner. At 18:35:40 the second payment arrived but the
test failed four checks because two ships needed another engagement. The same
two IDs were destroyed after 145 plus 47 and 145 plus 6 shots. The revised test
first allowed 340 shots. One subsequent run found only two ships, and another
needed 502 shots over two attempts against one Black Sun Advanced. A previous
payment flag also survived journal cleanup. The final test clears that flag
before and after the run, prioritizes lighter ships, visits additional patrols
and allows 720 shots on tougher targets. The final flight needed only the
lighter ships, so the higher limit was not exercised. The first-patrol runs
predate the additional RSF ownership checks. Havoc's two-mission flight
predates the extra payment flag cleanup. DevKit revisions are f0867e8,
b7bdb12 and 088ad3a. All 35 offline JTL tests passed.

### Measuring coverage

From DevKit, run `python -B scenarios/jtl/chain_report.py`. The report reads
numbered story entries from the nine squadron scripts, including their individual
ordering. It pairs receipts and rewards from a single passing sandbox flight
per squadron. It never joins separate runs to extend a chain. It excludes
staged lesson scenarios and counts neither duty missions nor Kessel mastery.
This is a journal coverage index. It cannot establish that every side branch
works or that unaided play is balanced.

The December 12 report shows 19 of 145 numbered story entries in continuous
runs from enlistment. Inquisition reached 3/16, Black Epsilon 2/18 and Storm
2/15. CorSec, Crimson Phoenix, Havoc, RSF, Smuggler and Vortex each reached
2/16. The next connected flights start with the earlier missions and extend
through Inquisition's fourth assignment or the other squadrons' third.
Earlier successful staged tests are separate evidence.

## Tier 1 final assignments and transfers (2026-12-12)

Run `lua5.3 docs/jtl/tests/tier-one.lua` from the Solo repository. The fixture
starts after two paid assignments with enough XP for lessons. It loads the actual
conversation templates, mission scripts and trainer handlers. Engine services,
ship movement, kills and journal storage are simulated. For each squadron it
follows the patrol split or direct escort, checks each escort destination, earns
500 credits, accepts the last assignment, then destroys the assigned group in
two orders (primary first and primary last). Both runs require a further 1,000
credits, four Tier 1 skills, Tier 2 and one trainer waypoint after a repeat visit.

The last lesson already advances an Imperial pilot. Sireen and Sinkko now offer
directions to Prisk Kith Vys and Fa Zoll at that point. Rhea's conversation
registers the screen her options reference and gives directions to Rikkh.
V3-FX checks for Vrovel's existing waypoint before creating another.

The separate DevKit flight `jtl/inquisition-final` passed 33 required checks on
`codex-tier` at 19:21 Eastern. Testcodex started with mission three paid and
invulnerability enabled. The client accepted the fourth mission from Sinkko,
verified ownership of the primary and four escorts, destroyed all five, landed
and collected 1,000 credits. This checkpoint run leaves the continuous campaign
count unchanged. The follow-up client results appear below.

## Tier 1 client finals (December 12, 2026)

Testcodex accepted the fourth assignment in conversation and earned 1,000
credits on each route. These checkpoint runs stage mission three and any
required prior skills. Invulnerability is enabled. The assigned ship IDs
matched the firing, hit and destruction records for all 33 ships across the
nine runs. The test does not issue a kill command or stage the fourth result.

| DevKit scenario under jtl/ | Sandbox | Start Eastern | Ships | Required checks passed |
| --- | --- | --- | ---: | ---: |
| inquisition-final | codex-tier | 19:21 | 5 | 33 |
| storm-final | codex-advance | 20:21 | 2 | 25 |
| black-epsilon-final | codex-finals | 20:08 | 2 | 24 |
| havoc-final | codex-finals | 20:15 | 5 | 34 |
| vortex-final | codex-advance | 20:12 | 5 | 34 |
| crimson-phoenix-final | codex-advance | 20:09 | 4 | 31 |
| rsf-final | codex-finals | 20:25 | 3 | 27 |
| corsec-final | codex-finals | 20:12 | 4 | 29 |
| smuggler-final | codex-advance | 20:16 | 3 | 25 |

Storm earned payment on the first run but lost a cleanup step record. The
rerun passed after allowing time for reward messages before restoring
faction. RSF initially approached to zero distance. A 300 m offset fixed
the approach. A nearby patrol then matched the escort model, so the owner
check blocked the shots. The passing run used the sandbox-only roster
overlay from `DevKit/tests/jtl_fixture/roster.py` to read the mission's IDs.
The ship selection, owner check, firing and return to Dinge all passed.

## Tier 2 openings (December 12, 2026)

The Lua test now continues from each earned referral through the next
trainer's first assignment, verifies exactly one new journal entry and
checks the Starships II lesson for Storm, Havoc and CorSec. Both target
orders pass for all nine squadrons. Lua supplies engine events and XP.

In separate sandbox client runs, Testcodex began with the prior referral,
four Tier 1 skills and Tier 2 staged. All nine trainers issued the expected
journal entry through conversation. Run `jtl/<squadron>-tier2-start` to
repeat. Counts below are required checks. Times are Eastern.

| Squadron | Trainer | First journal | Start | Checks |
| --- | --- | --- | --- | ---: |
| Inquisition | Fa Zoll | inspect/naboo_imperial_tier2_1 | 20:14 | 10 |
| Storm | Oberhaur | inspect/imperial_ss_1 | 20:15 | 12 |
| Black Epsilon | Prisk Kith Vys | recovery/corellia_imperial_16 | 20:20 | 10 |
| Havoc | Viopa | inspect/viopa_rebel_1 | 20:22 | 14 |
| Vortex | Vrovel | escort/vortex_mission_1 | 20:19 | 8 |
| Crimson Phoenix | Eker | escort/yavin_rebel_13 | 20:21 | 8 |
| RSF | Kaydine | assassinate/naboo_privateer_tier2_1a | 20:23 | 12 |
| CorSec | Rikkh | destroy/corellia_privateer_13a | 20:18 | 7 |
| Smuggler | Talon Karrde | patrol/tat_priv_quest_trans | 20:22 | 8 |

The Havoc run used `codex-finals` and the others used `codex-tier2`.
Viopa offered a second skill after the first test requested 60,000 XP and
the server reported 440,999. The passing test clears the remaining XP
after confirming the lesson. RSF, Vortex and Smuggler have distinct
opening and payout journals. These runs establish acceptance only. They
do not count as mission completions or extend the connected campaign.

### Tier 2 turn-ins and Tier 3 assignments, December 13

On the private `codex-jtl-five` restore, 12 headless runs passed 264 required
checks. The nine standard tests staged the final combat outcome and prior
skills. Trainers issued the receipt and referral, the pilot accepted the
first Tier 3 assignment, and reopening the conversation showed the active
mission. Times are Eastern. The four cash checks follow the configured
5,000-credit awards. The other five scenarios check the receipt only.

| Squadron | Start | Checks | Cash check | Extra lesson run |
|---|---|---:|---|---|
| Storm | 05:56:55 | 16 | Yes | |
| Black Epsilon | 05:57:48 | 20 | | |
| Inquisition | 05:58:44 | 15 | | 06:05:24, 23 checks |
| Crimson Phoenix | 05:59:36 | 27 | Yes | |
| Vortex | 06:00:39 | 14 | | |
| Havoc | 06:01:28 | 21 | | 06:07:29, 39 checks |
| CorSec | 06:02:25 | 19 | | 06:06:26, 26 checks |
| RSF | 06:03:18 | 16 | Yes | |
| Smuggler | 06:04:08 | 28 | Yes | |

Three extra runs started one lesson earlier with staged XP and the prior
mission result. The pilot learned Droid II, accepted the last Tier 2 mission
and then used the same staged combat result. Viopa also sent the pilot to
confront Vrak in Tyrena before offering the last assignment. The client
used GM travel between trainers. No flight or graphical map check is implied.

DevKit 1186b01 generates these private tests. From the DevKit root, run
`python -B scenarios/jtl/gen_tier23.py` and optionally repeat with
`--lessons`. Use `swg test run state/jtl-tier23/storm.json --as codex --sandbox NAME`
on a disposable restore. Lesson files are under `state/jtl-tier23-lessons`.

The offline Lua test reproduced early promotion from the last skill reply
in Storm, Inquisition, Crimson Phoenix, Vortex, Havoc and CorSec. It also
reproduced repeated payment in Storm, RSF and Smuggler. It now checks both
lesson orders, the active mission gate, replayed replies, and replacement
of deleted referral waypoints for Aqzow, Ramna and Vyrke. The Vyrke test
uses a mock building for the Emperor's Retreat cell.
