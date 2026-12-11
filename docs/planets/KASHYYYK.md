# Kashyyyk

Status 2026-12-10 (goal 7): **the main zone works in a sandbox. It is not installed.** The server Lua is in this
checkout but switched off: the zone is not in `ZonesEnabled` and not in `ExtraPlanets`. The client TRE is built
(`DevKit/mods/kashyyyk/kashyyyk.tre`). Nobody has looked at it in the real game client yet. The recipe this
followed is [ADDING-A-PLANET.md](ADDING-A-PLANET.md).

NGE Kashyyyk is eight zones. The playable one is `kashyyyk_main` (Kachirho and its forest; 4 km terrain with play
inside about -1000..1000). The others are instance zones: `kashyyyk_dead_forest`, `kashyyyk_hunting`,
`kashyyyk_rryatt_trail`, `kashyyyk_north_dungeons`, `kashyyyk_south_dungeons`, `kashyyyk_pob_dungeons`. All seven
terrains and snapshots are in the mod, but only `kashyyyk_main` is set up on the server.

## What is in the game

- **Terrain**: MTG's `kashyyyk_main.trn` (PTAT 0014, which the pre-CU client reads), with its height and colour
  bitmaps. The pack's own bitmaps did not match the buildings, so they were replaced.
- **1,427 snapshot objects**: Kachirho, its starport, the slave camps and the forest props.
  - They are converted from SOE's NGE buildout tables (SWG Source `datatables/buildout/kashyyyk_main/*.iff`).
  - Object ids are 0xC00000-0xC0058B, clear of every stock id and of Zeltros.
  - The pack's own `.ws` files are not used: their ids 1..N collide with stock objects.
  - Dropped: 1 mobile (`ep3_kachirho_qst_radio`).
  - The six instance zones were converted too, with ids 0xC10000 (dead forest), 0xC20000 (hunting),
    0xC30000/0xC40000/0xC50000 (north/south/POB dungeons) and 0xC60000 (Rryatt trail).
- **Server templates**: 311, all from `swg tre finish kashyyyk`. Each one's body comes from MTG where MTG has it.
  They live in `DevKit/mods/kashyyyk/server/custom_scripts/object/kashyyyk/` and are installed by the mod.
- **Travel**: Kachirho Starport at (-673, -152).
  - The starport building's server template brings its own travel terminal (inside), ticket collector and shuttle.
  - Travel point data: `bin/scripts/managers/planet/extra/kashyyyk_main.lua`.
- **Regions** (`bin/scripts/managers/planet/kashyyyk_main_regions.lua`):
  - Kachirho is a named no-build, no-spawn circle. The camp circles follow Stardust 3.
  - No-build strips cover everything outside the playable square.
  - One wildlife area covers the forest.
- **Wildlife**: eight Kashyyyk creatures in the spawn group `kashyyyk_main_forest`
  (`bin/scripts/custom_scripts/mobile/nge_planets/`: `creatures/`, `lairs/`, `spawn/`).

  | Creature | Level | Skeleton (all stock pre-CU) |
  |---|---|---|
  | uller | 25 | bear |
  | Kashyyyk bantha | 30 | bantha |
  | mouf | 30 | stock `object/mobile/mouf.iff` |
  | walluga | 35 | acklay |
  | minstyngar | 35 | simian_ape |
  | kkorrwrot | 40 | acklay |
  | webweaver | 45 | spider |
  | katarn | 50 | cat_predatory |

  - Each has a lair (thicket or dead log) and a herd (no building). Lairs spawn at level -5 to +10.
  - Stats are copied from stock creatures of the same level. Names are `customName`s, because the stock
    `mob/creature_names.stf` does not have them.
  - The client templates and art come from MTG (`DevKit/mods/kashyyyk_creatures`, merged into `kashyyyk.tre`).
- **Town life (Kachirho)**: `custom_scripts/screenplays/planets/nge_planets_towns.lua`, only when the zone is enabled.
  - 10 Wookiee villagers in the ground village east of the starport, 4 guards, 2 Wookiee traders (junk dealers).
  - A bartender and six patrons at the tree-top bar (the snapshot's `frn_kash_bar`, platform at z 158). A GM
    teleport lands on the ground, so they are only reached on foot.
  - Bank, bazaar and mission terminals beside the starport (the snapshot has no working terminals). Destroy
    missions use the eight Kashyyyk lairs (`nge_planets/missions.lua`).
  - NPC templates in `custom_scripts/mobile/nge_planets/town/`, stock Wookiee models only.
- **Client region**: `datatables/clientregion/kashyyyk_main.iff` and `string/en/kashyyyk_main_region_names.stf`
  give the "Kachirho" region name.
- **Weather**: off, because `weather_manager.lua` has no Kashyyyk table. **GCW**: off.

## Tests

Sandbox `nge-planets` (restored from backup `20261210-212504-before-nge-planets-sandbox`, slot 6). Build tree
`/opt/swgemu-build/nge_planets`, with the two C++ fixes below. Tester `kit`.

- `planets/kashyyyk-main`: **6 passed, 0 failed.**
  - Zones in.
  - `/getobjvars 12582929` shows the starport as a snapshot object: `TravelBuildingObject`, template
    `object/building/kashyyyk/mun_kachirho_starport.iff`, zone `kashyyyk_main`.
  - The starport's ticket collector and shuttle are outside; its travel terminal is in the starport's cell.
- `planets/nge-wildlife`: **4 passed, 0 failed.** A kkorrwrot spawned near the walking tester on Kashyyyk (and a
  blistmok on Mustafar).
- `planets/nge-towns` (12-10): **17 passed, 0 failed** (villagers, guards, trader, the three terminals, the tree-bar
  bartender; and the same at Mensix).
- `planets/kashyyyk-travel` (12-10, with the underscore ticket fix 391483feef): **11 passed, 0 failed.** Naboo ->
  Kachirho (1,750) and back. The Kachirho travel terminal is in the starport's cell, more than 8 m from the pad, so
  the scenario buys from inside the cell.
- `planets/nge-sweep`: **21 passed, 0 failed.** Naboo -> Kashyyyk -> Naboo -> Mustafar -> Naboo -> Zeltros -> Naboo,
  with each fare checked and no direct Mustafar -> Zeltros route.
- `planets/nge-heights`: **2 passed** (zone-ins). It records where the server puts the tester.
- **Terrain heights.** The server's terrain height matches DevKit `terrain.py` exactly at six points:
  - (200,-400) 23.23
  - (-300,600) 6.26
  - (800,-200) 64.85
  - (-673,-152) 18.82
  - (0,0) 3.92
  - (-500,-100) 18.03

  These were read with `getTerrainHeight` from a probe screenplay in the sandbox only. The buildings sit on that
  terrain: the median gap between a building and the terrain under it is 0.36 m.
- **core3.log**: the zone loads (terrain, 15 regions, 1,427 snapshot objects, fares, no weather).
  - The only new warning: `thm_kash_rodian_bannerpole_s01` "could not open lua derv
    object/static/base/static_flagpole_base.iff". This is the same harmless kind as the stock `base_vehicle` lines.

## C++ changes (this checkout)

- `PlanetManagerImplementation::loadSnapshotObject`: a snapshot object whose server template is not registered
  is now skipped and logged. It used to dereference null and crash the server at zone start.
- `DetailAppearanceTemplate`: CU/NGE LOD files name their child meshes with the full path
  (`appearance/mesh/...`). Core3 prefixed `appearance/` again and got no mesh. A `/teleport` near such an object
  then crashed the server in `CollisionManager::getWorldFloorCollision`; Mustafar's Mensix area did this every
  time. Both paths are now accepted. A LOD without a usable mesh logs an error and has no collision instead of
  crashing.
- `TeleportCommand` (12-10): a `/teleport` without a height used to land on the first floor down from the sky,
  which on Kashyyyk is the wroshyr canopy (120-210 m up). When that floor is more than 60 m above the terrain, the
  teleport now takes the highest floor just above the terrain instead. `planets/nge-heights` now lands at 23.2,
  6.8 and 65.1 (terrain 23.2, 6.3, 64.9); before the fix it landed at 143.4, 216.1 and 231.0.

## Known problems

- **Two terrain shaders are named by SOE build paths** (`s/swg/ep3/data/.../dirt_coolmud_a1.sht`,
  `ptch_mushroommud.sht`), so neither client nor server finds them. `swg tre planet check` lists them. The client
  should fall back to a default shader; check this in game.
- **Fixed 12-10**: the `thm_kash_rodian_bannerpole_s01` warning. Its base template was registered after it; `swg tre
  finish` now writes `.../base/...` includes first.
- **Texture overlap.** The mod ships `mouf`/`uller`/`walluga`/`webweaver` trophy textures that differ from
  `nge_decor`'s. Kashyyyk sits above `nge_decor`, so its copies win.
- **Nobody has looked at it in the real client yet**: buildings, doors (the pack's older `door_style.iff` was
  removed, so the stock 124-row table is used) and the starport.

## Install (owner/coordinator)

See "Current stack" in [ADDING-A-PLANET.md](ADDING-A-PLANET.md#current-stack-zeltros-kashyyyk-mustafar): the
client and server TRE order, `ZonesEnabled`, `ExtraPlanets` and the template install. Kashyyyk's registration
(travel column, fares 1,750 to Corellia, Naboo and Tatooine, galaxy map button at 110,200, datapad map page) is in
`planets_registry.tre`. Kashyyyk tickets need the underscore planet-name fix in `PurchaseTicketCommand.h`.

## Sources and credit

- Terrain, bitmaps and server template bodies: the MTG server and client (`Reference Library`, mtg_planets.tre
  and patches). Used as a library, not mounted.
- Client art (buildings, props): the "Kashyyyk for pre-CU" community pack (`DevKit/mods/kashyyyk`), and files
  harvested from MTG.
- Object placement: SOE's buildout tables, from the SWG Source client files.
- Creatures: client templates and art from MTG; names, roles and planet lists from SOE's `creatures.tab` as
  carried by Stardust 3. Stats are our own, copied from stock creatures of the same level.
- Region circles and the travel point position: Stardust 3 (AGPL-3.0 Core3 fork), file
  `managers/planet/kashyyyk_main_regions.lua` and `planet_manager.lua`. Only the data was taken; nothing from its
  14 BBY timeline.

## Remaining work (plan)

1. **More creatures.** Bolotaur and the named variants; Stardust's per-area spawn groups (`mobile/spawn/kashyyyk_*`)
   and loot groups (`loot/groups/kashyyyk`). Creature names in `mob/creature_names.stf` instead of `customName`.
2. **Kachirho NPCs and quests.** Stardust has screenplays and conversations: `screenplays/kashyyyk/quest/forest`
   (42 files), `trando` (25), `hunt` (58), `myyydril` (30), `avatar` (13), `rryatt` (12), with
   `mobile/conversations/kashyyyk/*`. They lean on Stardust's quest/journal C++ (see the Stardust 3 survey in the
   Reference Library), so each one needs checking against our server first.
3. **Instance zones.** Snapshots are ready. Each needs a `planet_manager` table, regions, `ZonesEnabled` and a way
   in: Stardust uses zone-gate objects and `switchZone`; Ghosts uses one terrain with teleport doors.
4. **Weather table, `activeZones` resources and `CitiesAllowed` row**, when wanted.
5. **Check in the real client** that a GM teleport lands on the ground among the trees, and that the starport
   arrival (travel point height 18) is on the pad.
