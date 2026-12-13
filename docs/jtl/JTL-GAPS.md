# JTL: what we have and what is missing

Survey of the Solo checkout (level with upstream `403893d`, plus Solo commits), 2026-12-07. Read-only. Evidence paths
are relative to `MMOCoreORB/`. Skill grants were checked against the client's `datatables/skill/skills.iff` and
`datatables/crafting/schematic_group.iff` (via `swg tre show`).

## 0. The switch (fixed 2026-12-07)

`Core3.JTL.JTLEnabled` (`src/conf/ConfigManager.h:835`) defaults to **false**, and nothing set it, so 16
trainer/greeter conversations answered with their `no_jtl` screen. It is now set in `bin/conf/config.lua`
(`JTL = { JTLEnabled = true, LaunchFromDevice = false }`), synced and live.

Tests: `DevKit/scenarios/jtl/new-pilot-{corsec,rsf,havoc}.json` sign a non-pilot up with Rhea (Coronet), Dinge (Theed)
and Kreezo (Tyrena), check the novice box and the first patrol quest's "Mission Received" line. They snapshot the
tester's pilot boxes first (revoke all, remember which existed) and grant them back afterwards, and clear quests,
squadron and pilot tier at both ends. Notes:
- Space quests are journal quests: `/listActiveQuests` does not show them.
- Testkit flies on Character Builder certifications (abilities), not pilot boxes, and owns certified ships, so the
  "no ship, here are starter codes" branch is not exercised yet (it needs a character with no certified ship).
- `jtl/corsec-patrol-1` flies CorSec quest 1: launch from Talus (it launches into Corellia space, ~4 km from nav
  point 1), nav points 1 and 2, then the split: 20 s later the patrol completes silently and 4 Black Sun fighters
  attack (`destroy_surpriseattack`). Rhea calls it done only when both are complete and pays on the next visit.
  Any destruction of an attacker counts, so the test shoots attacker 1 with guns and uses `/kill` (then `/kill -area`)
  for any that dodge or fly out of view. A teleport from space ignores the cell id: land first, then step inside.
- Trainers record paid rewards in quest-status keys `<oid><quest>:reward` that `/script clearallquests` leaves; the
  reset removes them with `/script removequeststatus {myoid}...` (`{myoid}` is filled in by `swgkit/tester.py`).
- Kreezo only refuses negative Rebel standing; the tester does not need to be Rebel. The tests take the
  gender-neutral "(Shrug)" route.

`Core3.JTL.LaunchFromDevice` (launch from the datapad anywhere) stays off: a design choice, not a gap.

## 1. Works today (upstream code, mostly verified by `DevKit/scenarios/jtl`)

- 10 space zones: Corellia, Tatooine, Naboo, Endor, Lok, Yavin 4, Dantooine, Dathomir, light1 (Kessel), heavy1 (deep
  space). Spawns in all 10 (56-120 entries each; heavy1 has 10 plus Freedom Station and a Star Destroyer). 1,926 NPC
  ship templates, capital ships included (Star Destroyer, Nebulon-B, corvettes; no Mon Cal cruiser).
- Flight, launch, land (starport and station dialogs), dock/undock and station repair, hyperspace between zones,
  interrupted jumps.
- Space combat: projectiles, missiles, countermeasures, shields/armour/component damage, component disable, ship
  destruction, death back to the launch point, ship recovery, space XP and faction points, NPC ship loot (952
  component items, 52 tiered faction groups).
- Ship AI: behaviour trees, squadrons, evade, patrol, capital-ship turrets, dynamic spawns.
- POB ships: interiors, permissions, plasma conduits and leaks, turret stations, passengers through hyperspace.
- Components: install/uninstall/slot repair, reverse engineering (component analysis tool), 53 droid commands through
  `/droidcommand`, chassis to deed and back, chassis dealers in 16 cities (~40 chassis).
- Shipwright: 288 schematics loaded, every skill group's schematics present.
- Solo extras: companions as turret gunners and wingmen (live).

## 2. Content gaps (Lua, `bin/scripts/screenplays/space/`)

| Squadron | Faction | State |
|---|---|---|
| CorSec (Rhea, Rikkh, Ramna, Turoldine) | Neutral | T1-T4 written, no master mission |
| RSF (Dinge, Kaydine, Dulios) | Neutral | T1-T3 written, **T4 missing** |
| Havoc (Kreezo, Viopa, Aqzow, Arkon) | Rebel | T1-T3 reachable; **T4 written but Arkon's convo is commented out** |
| Vortex, Crimson Phoenix | Rebel | 21-line stubs, convos commented out |
| Smuggler Alliance | Neutral | 22-line stub |
| Inquisition, Black Epsilon, Storm | Imperial | 21-line stubs, **no Imperial trainer at all** |

- **Imperial pilots have no path:** no trainer conversations, no quests, and `grantStarterShip()` is only called by
  the Rebel/neutral T1 trainers (Kreezo, Rhea, Dinge).
- No space tutorial.
- Duty missions: destroy and escort are real; patrol/rescue/recovery are thin; delivery-no-pickup is a dummy.
- Space stations only offer landing and repair (no missions). Talus station has a TODO for smuggler lines.
- None: space collections, space GCW, space bounty/terminal missions, Kessel/Nym story content.
- No chassis blueprints drop from kills (only the Firespray fragments); no missile/countermeasure loot.

## 3. System gaps (C++, `src/server/zone/`)

- **Every pilot special ability is a stub.** The four "procedures" boxes and the master box of each pilot tree grant
  them (checked in `skills.iff`), but each command just calls the ground `doCombatAction`:
  Rebel `iffscramble, jstart1-3, eshields, vrepair, vrepairother, inspacerepair, inspacereload, inspacerr`;
  Imperial `pumpreactor, eweapons, bstrike1-3, nblast`; Neutral `ethrust, ptrap1-2, iffscramble, epulse1-3`.
  So a quarter of every pilot tree does nothing.
- **Pilot skill mods do not touch ship stats:** no `getSkillMod` calls in ship or space combat code; only the
  `cert_*` checks gate which ships you can fly.
- **Static collision is off:** `CollisionManager::checkShipCollision` is commented out in
  `packets/ship/ShipUpdateTransformCallback.h:271`, so ships fly through stations and asteroids.
- Stubs: `/comm` (`CommCommand.h`), `TurretFireCommand.h`, `InitializeComponentCommand.h`,
  `UnassociateDroidControlDeviceWithShipCommand.h`, `AssignDroidCommand.h`; escape pod has no pod object.
- Empty shells: `CapitalShipObjectImplementation.cpp`, `SpaceStationObjectImplementation.cpp`,
  `MultiPassengerShipObjectImplementation.cpp`.
- Spawn observer does not top spawns back up to max (`SpaceSpawnObserverImplementation.cpp:45` TODO); AI reaction
  chat TODO (`ShipAiAgentImplementation.cpp:1984`).
- Atmospheric flight: built 2026-12-07, see `ATMOSPHERIC-FLIGHT.md` (non-POB ships; the 192 m close-object range
  is still the main limit).
- Missing outright:
  asteroid mining (`ServerAsteroidDataListen` is a stub), salvage, space bounty hunting.
- Missing zones: Kashyyyk, Ord Mantell (later expansions; would need client assets checked first).

Not gaps: 22 space schematic scripts (basic_* components, 8 analysis tools, X-wing boosters) are not in
`schematics.lua`, but no skill group grants them either; they are dev leftovers.

## 4. Suggested order (suggested, owner decides)

1. ~~Turn `JTLEnabled` on and add T1 sign-up scenarios~~ (done 2026-12-07). ~~Fly the first patrol quest to
   completion~~ (done: `jtl/corsec-patrol-1`). Next: the rest of CorSec T1 (destroy, patrol 3, assassinate) and the
   RSF/Havoc first quests.
2. Restore Havoc T4 (uncomment Arkon, fix his convo template) and check the tier labels.
3. Pilot specials, one tree at a time (each needs a real effect on the ship plus a scenario).
4. Imperial pilot path: a trainer, starter ship and T1 quests (biggest content hole; the faction has none).
5. Static collision behind a config flag, measured for CPU.
6. RSF T4, remaining squadrons, space content for solo (events, mining) per goals.
