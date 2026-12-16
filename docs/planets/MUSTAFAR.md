# Mustafar

Status 2026-12-10 (goal 7): **works in a sandbox, not installed.** The server Lua is in this checkout but switched
off: the zone is not in `ZonesEnabled` and not in `ExtraPlanets`. The client TRE is built
(`DevKit/mods/mustafar/mustafar.tre`). Nobody has looked at it in the real game client yet. The recipe this
followed is [ADDING-A-PLANET.md](ADDING-A-PLANET.md).

Mustafar (Trials of Obi-Wan / "Secrets of Mustafar") is one 16 km terrain.
- The main map is the four NGE buildout quadrants, x -6880..1120, z -1024..6976.
- East of x 1552 and south of z -1024 are the NGE instance areas on the same terrain: volcano, droid army,
  caves, factories, Old Republic facility.

## What is in the game

- **Terrain**: MTG's `mustafar.trn` (PTAT 0014) with its bitmaps.
- **3,760 snapshot objects**: Mensix Mining Facility (a 30-cell building), the mining outposts, Jedi ruins, the
  bandit and miner camps, and the first copy of each instance area.
  - They are converted from SOE's NGE buildout tables (SWG Source `datatables/buildout/mustafar_*`).
  - Ids are 0xC80000-0xC80EAF.
  - The pack's `.ws` files were unusable: their ids collide with stock, and their objects sit 96/544 m off in z.
  - Buildings sit on the terrain: the median gap is 0.94 m.
- **Server templates**: 293, from `swg tre finish mustafar`
  (`DevKit/mods/mustafar/server/custom_scripts/object/mustafar/`).
- **Travel**: Mensix Mining Facility, at (-2540, 224.6, 1662) on the town ground (moved 12-16, SWG-121, see Known problems).
  - Mustafar has no starport building, so `custom_scripts/screenplays/planets/nge_planets_travel.lua` puts down
    the shuttle, ticket collector and travel terminal there. This is the pattern from SWG Ghosts.
  - Travel point data: `bin/scripts/managers/planet/extra/mustafar.lua`.
- **Regions** (`bin/scripts/managers/planet/mustafar_regions.lua`):
  - Mensix is a named no-build, no-spawn circle. The camps and ruins are circles as in Stardust 3.
  - The instance areas and the map edges are no-build and no-spawn.
  - Six wildlife areas: smoking forest, burning plains, nesting grounds, crystal flats, mining area, Berken's flow.
- **Wildlife**: five Mustafar creatures (`bin/scripts/custom_scripts/mobile/nge_planets/`: `creatures/`, `lairs/`,
  `spawn/`), one spawn group per wildlife area.

  | Creature | Level | Areas | Skeleton |
  |---|---|---|---|
  | lava flea | 60 | mining area, crystal flats | `lava_flea` (new, in `mustafar.tre`) |
  | xandank | 70 | mining area, smoking forest, nesting grounds | `nexu` (new, in `mustafar.tre`) |
  | blistmok | 75 | crystal flats, burning plains, nesting grounds | `dinosaurid` (already in the client chain) |
  | tulrus | 80 | smoking forest, nesting grounds, Berken's flow | `reek` (already in the client chain) |
  | jundak | 85 | burning plains, Berken's flow | `jundak` (new, in `mustafar.tre`) |

  nge_creatures2 (12-12, `DevKit/mods/nge_creatures2`) adds the NGE variants (smoldering lava flea 65, onyx-plated
  xandank 75, blistmok shrieker 78 and trampler 80, magma-drenched tulrus 85, jundak devourer 88) and two one-at-a-time
  bosses: xandank patriarch 90 (nesting grounds) and Sher Kar 100 (Berken's flow).
- **NPCs** (nge_mustafar_npcs, 12-12, `DevKit/mods/nge_mustafar_npcs`): Mustafarian bands (passive, 60-66) in the smoking
  forest, nesting grounds and burning plains; salvage bandit camps (66-76) in the mining area, crystal flats and Berken's
  flow; malfunctioning mining droids (62-82) in the mining area and crystal flats. Flag: the Mustafarian species skeleton
  is new to the pre-CU client; check in the real client that they animate.

  - Each has a lair (fire rocks); lava flea, xandank and tulrus also roam as herds (no building). Lairs spawn at level -5 to +10.
  - Stats are copied from stock creatures of the same level. Names are `customName`s.
  - **Flag**: lava flea, xandank and jundak use skeletons and animations that pre-CU never had (taken from MTG,
    `DevKit/mods/mustafar_creatures`). Check in the real client that they animate.
- **Town life (Mensix)**: `custom_scripts/screenplays/planets/nge_planets_towns.lua`, only when the zone is enabled.
  - On the plateau west of the pad: 8 miners, 2 security guards (2 more on the pad), and a cantina crowd (barkeep,
    miners and stock patrons) around the cantina marker.
  - Bank, bazaar and mission terminals (the snapshot has only switched-off props). Destroy missions use the five
    Mustafar lairs (`nge_planets/missions.lua`).
  - NPC templates in `custom_scripts/mobile/nge_planets/town/`, stock miner and mercenary models.
- **Client region**: "Mensix Mining Facility" (`datatables/clientregion/mustafar.iff`,
  `string/en/mustafar_region_names.stf`).
- **Weather**: off. **GCW**: off.

## What was changed in the pack

Source: `Reference Library/mods/planets/mustafar_forprecu_wip`, imported with `swg tre import-pack`.

- **Removed 108 files that replaced stock files**: bloom effects, trophies, terminals, weapons and pixel programs.
  The list is in the manifest (`replaces_stock_removed`).
- **Removed broken or unused files**:
  - `snapshot/mustafar se.ws`
  - `effect/lava.eft` (named missing lava programs)
  - `effect/e_particle_alpha_vert_lit_fog_grad.eft` and its vertex program (NGE effect format)
- **Re-pointed shaders**: `pt_mustafar_distant_volcano_01/02/03.sht` use the stock `e_particle_alpha.eft`.
- **Added from MTG**: 6 dungeon POBs, the geode, 4 collection items and the terrain (`DevKit/mods/mustafar_harvest`).

## Tests

Sandbox `nge-planets` (slot 6), build tree `/opt/swgemu-build/nge_planets`, tester `kit`.

- `planets/mustafar`: **6 passed, 0 failed.**
  - Zones in at Mensix.
  - `/getobjvars` shows the cantina (13110707) and the mining facility (13110003) as snapshot objects with their
    server templates.
  - The travel terminal, ticket collector and shuttle stand on the pad.
- `planets/nge-wildlife`: a blistmok spawned near the walking tester.
- `planets/nge-towns` and `planets/nge-sweep`: see [KASHYYYK.md](KASHYYYK.md#tests).
- Testers can die to Mustafar creatures; the planet scenarios start with `gmrevive`.
- `planets/mustafar-travel` (12-10, all three planets and `planets_registry.tre` in the sandbox): **9 passed,
  0 failed.** Bought Naboo -> Mensix (2,000 credits), rode the shuttle, landed on the pad, was refused a Mustafar
  -> Lok ticket (no fare), bought Mensix -> Theed and rode home. The first run landed at garbage x/y: a travel
  point with `landingRange = 0` breaks the arrival randomizer, so both new planets now use 3.
- **Terrain heights.** The server matches DevKit `terrain.py` exactly at seven points (from `/teleport` where no
  object is in the way, and from a sandbox-only `getTerrainHeight` probe):
  - (-4000,3000) -5.0
  - (-1500,3000) 232.31
  - (0,4500) 166.71
  - (-5000,500) 147.65
  - (-2560,1700) 274.35
  - (-2475,1625) 104.30
  - (-2420,1767) 105.05
- **core3.log**: the zone loads (terrain, 17 regions, 3,760 snapshot objects). It logs no warning or error that
  the other sandboxes do not already have.
- **The first run crashed the server on `/teleport` to Mensix.** The cause was a null mesh in an NGE LOD, now
  fixed in `DetailAppearanceTemplate` (see [KASHYYYK.md](KASHYYYK.md), "C++ changes").

## Known problems

- **Mensix landing deck (fixed 12-11, commit 834ee2910a).** The old point (-2475, 1625, z 230), taken from SWG
  Ghosts / Stardust 3, was off the south edge of the deck, over terrain at z 104. The deck is part of the mining
  facility's r0 exterior mesh (`thm_must_mining_outpost_r0`, a CMPA of three parts) and has server collision.
  - A server floor grid (`/teleport` + `where`, 4 m steps) shows the deck top at z 240.9 from x -2484 to -2468,
    y 1644 to 1668, a step at z 230 at x -2492 to -2488, and the plateau at z 225 west of it.
  - (12-11) The travel point, shuttle, ticket collector and terminal were put at (-2480, 1656, z 241); the two pad guards
    are on the z 230 step.
  - Server floor collision only tested objects whose centre is within 128 m. The deck's south end is up to 150 m
    from the facility centre (-2420.5, 1767.1), so (-2484, 1644) landed on the plateau (225) instead of the deck.
    New per-planet `floorCollisionRange` in the planet table (`PlanetManager`, default 128, only raised, max 512);
    Mustafar sets 200. No other planet changes.
  - Test: `DevKit/scenarios/planets/mustafar-pad.json` 4/4 in sandbox nge-planets.
  - **Superseded 12-16 (SWG-121).** In the real client the 241 spot has no floor: the owner hung over lava with the
    shuttle, droid and terminal floating, the floor "going in and out". The client walks on the facility's outside
    walkable floor (`thm_must_mining_outpost_r0_mesh_r0_collision_floor.flr`); it has nothing at (-2480, 1656), a
    deck at z 222.4 (x -2526 to -2472, y 1594 to 1648) and the step at 230. The server's floor test used the
    building's lowest-detail render mesh instead (and stopped after the first model part with a hit), so the two
    disagreed; the server also sets a moving player's height to its nearest floor (`DataTransform.h`).
  - Fix: `CollisionManager.cpp` tests a building's cell-0 floor mesh (the client's walkable floor) when it has one,
    for all world floor heights. The travel point, shuttle, collector and terminal moved to (-2514, 1612, z 222.4).
    Side effect: `/teleport` onto most building roofs now lands on the ground, as the client has no roof floors.
  - `/teleport` without a cell still lands on the terrain where the first floor is over 60 m up (TeleportCommand),
    which is most of the deck (70-90 m above the terrain). Ride the shuttle or `/teleport -2520 1598 mustafar`.
  - **Real client, 12-16 14:45: still falls through the deck.** The owner landed at (-2514, 1612, 222.4), stood,
    then fell to the terrain (z 146). The client should load the same r0 floor (`CollisionProperty::initFloor`), so
    the cause is in the client (open, Codex lane). The travel point, shuttle, collector and terminal moved again, to
    the town ground at (-2540, 1662, z 224.6) (server ground 224.5-225.3 from x -2540 to -2524, y 1648 to 1664),
    where the owner had walked and the town NPCs and terminals stand.
- **The terrain's 12 NGE effects are now in** (12-10, `DevKit/mods/mustafar_fx`, from SWG Source): 11 particle
  systems (`must_lava_*`, `must_steam_geyser_*`, `must_lightning_1`, ...) and `rock_must_scorched_tiny.apt`. The
  pre-CU client reads their formats (PEFT 0002, emitter 0014, as the ninja-client source shows); `finish`
  converted the rock's DTLA 0008 LOD. `swg tre planet check mustafar` has 0 errors. Not seen in the real client yet.
- **Bone file overlap.** The mod's `thm_all_humanoid_bone_skull/spine` meshes differ from Kashyyyk's. Mustafar
  sits on top, so its copies win.
- **No `datatables/environment/mustafar.iff`** (optional). `texture/ui_map_mustafar.dds` is drawn by
  `swg tre planet map` (in `mustafar.tre`).

## Install (owner/coordinator)

See "Current stack" in [ADDING-A-PLANET.md](ADDING-A-PLANET.md#current-stack-zeltros-kashyyyk-mustafar): the
client and server TRE order, `ZonesEnabled`, `ExtraPlanets` and the template install. Mustafar's registration
(travel column, fares 2,000 to Corellia, Naboo and Tatooine, galaxy map button at 440,300, datapad map page) is in
`planets_registry.tre`.

## Sources and credit

- Terrain and dungeon buildings: MTG (library).
- Client art: the "Mustafar for pre-CU (WIP)" community pack.
- Object placement: SOE's buildout tables (SWG Source).
- Creatures: client templates, art and skeletons from MTG; names and areas from SOE's `creatures.tab` and the
  DSRC wildlife regions as carried by Stardust 3. Stats are our own, copied from stock creatures of the same level.
- Effects: SOE's NGE particle systems and rock, from the SWG Source client files.
- Region circles and the Mensix travel point: Stardust 3 (AGPL-3.0 Core3 fork) and SWG Ghosts
  (`custom_planet_travel_services.lua`). Only the data and the pattern were taken.

## Remaining work (plan)

1. **More creatures.** Kubaza beetle, Sher Kar and the Mustafarians (MTG client templates exist); Stardust's
   `mobile/custom_content/som` for named variants and its 34 DSRC wildlife regions for finer placement.
2. **Quests.**
   - Stardust has `screenplays/mustafar/quest` (29 files plus 32 conversation screenplays) and
     `mobile/conversations/mustafar` (35).
   - The SoM loot is in `loot/items/mustafar` and `loot/groups/mustafar`; the cube loot is in
     `tangible/loot/mustafar/cube_loot`.
   - These need the quest/journal C++ that Stardust carries; check each one before porting.
3. **Instance areas.**
   - The first copy of each area is in the snapshot but closed off by no-spawn regions.
   - They need entry points (zone gates or `switchZone`) and their encounters: Old Republic facility, droid
     army, volcano, Sher Kar cave, Jedi ruins.
4. **Weather, `activeZones` resources, `CitiesAllowed`**, when wanted.
