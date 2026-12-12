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

  nge_creatures2 (12-12, `DevKit/mods/nge_creatures2`) adds fern bicker 20, pug jumper 22, ro-roo 25, jyykle vulture 28,
  sathog 35, varactyl 40, uwari beetle 42 and bolotaur 48 to the same spawn group (NGE client templates).
- **NPCs** (nge_kashyyyk_npcs, 12-12, `DevKit/mods/nge_kashyyyk_npcs`): forlorn Wookiees 22 (passive), mad and anguished
  Wookiees 25-28, Trandoshan researchers 30, feral Rryatt Wookiees 35 and Blackscale berserkers 45, in groups in
  `kashyyyk_main_forest`; 31 NGE looks on the stock Wookiee and Trandoshan bodies.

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
- `floorMaxAboveGround` (12-11, `PlanetManager.idl`, `PlanetManagerImplementation.cpp`, `CollisionManager.cpp`):
  a per-planet setting in the style of `floorCollisionRange`. When the first floor down from the sky is more than
  that far over the terrain, `CollisionManager::getWorldFloorCollision(x, y, zone)` lands on the ground (or a
  floor just above it), like the `/teleport` rule. It covers every caller of the floor test from the sky:
  `getWorldFloor` in Lua, AI path points, NPC spawn points, shuttle arrivals. Default 0 is off, so planets
  without the setting are unchanged. The six instance zones set 60; `kashyyyk_main` does not (see "Heights").

## Known problems

- **Fixed 12-11: missing terrain files.**
  - Two shaders in `kashyyyk_main.trn` were named by SOE build paths. They now point at the stock
    `shader/dirt_coolmud_a1.sht` and `shader/ptch_mushroommud.sht`.
  - Three dead-forest plant models (`decd_bush_dead01/02`, `decd_plant_dead`) are now in the mod, from MTG (stock
    formats).
  - `kashyyyk_north_dungeons.trn` named `decd_wasaka_tree_a1.apt`, which exists nowhere. It now uses
    `decd_wasaka_tree_s01.apt`.
  - `swg tre planet check` shows 0 errors on all seven terrains. `kashyyyk.tre` md5 is
    `9340605aa539dd4af842c5d2cdc116b0`; the old files are in `DevKit/state/kashyyyk-shaders` and
    `kashyyyk-plants`.
- **Fixed 12-11: the Rryatt Trail had no ground.** The trail is terrain, raised by height bitmaps, not objects.
  - SOE's bitmaps are not square (640x512, 425x313, 250x100, 500x250). Core3's `TargaBitmap` only reads square
    images, so MTG padded them to square with empty rows. Core3 then stretched the padded image over the area, and
    the trail by the gate came out at z 0 under walkways at 171.
  - The mod now carries SOE's six Rryatt bitmaps (`kashyyyk_rryatt_trail_height`, `_flora`, `_level_4_ht`,
    `_level_4_path`, `_level_5_ht`, `_level_5_path`) stretched to square, which Core3 maps the same way as the
    client maps the originals. Snapshot objects now sit on the terrain (median 0.15 m off on levels 1-2, 0.48 m on
    level 4; before, 1 of 150 within 1.5 m).
  - `kashyyyk.tre` md5 is `f67b9cc7233a6be0b422ffd32149dbbf`; the MTG files and the previous TRE are in
    `DevKit/state/kashyyyk-rryatt-bitmaps`. `swg tre planet check` shows 0 errors.
  - The hunting grounds and `kashyyyk_main` also use MTG's padded bitmaps, but their objects sit on the terrain
    (median 0.05 and 0.6 m off), so they are left alone.
- **Fixed 12-10**: the `thm_kash_rodian_bannerpole_s01` warning. Its base template was registered after it; `swg tre
  finish` now writes `.../base/...` includes first.
- **Texture overlap.** The mod ships `mouf`/`uller`/`walluga`/`webweaver` trophy textures that differ from
  `nge_decor`'s. Kashyyyk sits above `nge_decor`, so its copies win.
- **Nobody has looked at it in the real client yet**: buildings, doors (the pack's older `door_style.iff` was
  removed, so the stock 124-row table is used) and the starport.

## Instance zones (12-11, sandbox only, switched off)

The six NGE instance areas are set up as **separate zones**, as Stardust 3 does. The owner has not chosen
between this and the Ghosts-style approach; both are laid out below, and this one is easy to drop.

### The choice

| | Separate zones (built) | Ghosts style |
|---|---|---|
| What it is | Each instance area is its own zone with its own NGE terrain and snapshot. Players walk through the gate doors in the snapshots and change zone. | Everything on one terrain. Ghosts built its own 1.3 MB `kashyyyk.trn` and uses 12 teleporter screenplays (radial on a door, `switchZone` to another spot) between areas. |
| Fidelity | The real NGE areas, coordinates and gate doors. Stardust's quest and spawn data (NGE coordinates) fit without conversion. | Areas re-made by hand. NGE quest coordinates would need converting. |
| Work | Done: tables, regions, gates, a few creatures, 6 scenarios. | A new terrain, re-placed buildouts, new doors. |
| Server cost | One zone each: idle cost below. | One zone in total. |
| Client | Each zone is a scene change with a loading screen. | No loading screen between areas. |

### What is set up

- **Zones**: `kashyyyk_dead_forest`, `kashyyyk_hunting`, `kashyyyk_rryatt_trail`, `kashyyyk_north_dungeons`,
  `kashyyyk_south_dungeons`, `kashyyyk_pob_dungeons`.
  - Each has a planet table `bin/scripts/managers/planet/extra/<zone>.lua` (no travel point, no weather, no GCW)
    and regions `bin/scripts/managers/planet/<zone>_regions.lua`: one no-build, no-spawn rectangle over the zone.
  - Terrain and snapshot come from `kashyyyk.tre`.
- **Ways in and out**: `bin/scripts/custom_scripts/screenplays/planets/kashyyyk_instances.lua`.
  - It puts a radial (use) on the NGE gate doors that are already in the snapshots. Gate lines and arrival points
    follow Stardust 3, which took them from the live `zone_transition.tab`.
  - A link is only set up when both its zones are enabled.

| From | Door id | To (arrival) |
|---|---|---|
| Kachirho west gate (kashyyyk_main) | 12583046 | Dead Forest (84, 26, -460); back to (-756, 18, 245) |
| Kachirho south gate | 12583043 | Hunting grounds (658, 8, 666); back to (203, 18, -425) |
| Kachirho north gate | 12583045 | Rryatt Trail (-3817.3, 171.7, 3361.3); back to (-63, 19, 827) |
| Kachirho north-east stone gate | 12583044 | North dungeons, Blackscale slave camp (-3277.7, 20, 2853.1); back to (415, 18.3, 962) |
| Hunting grounds second gate | 12715211 | South dungeons, the islands (-3080, 15.5, 3378); back to (-87, 23.9, -249). **Solo choice**: live reached the islands by a pilot NPC. |
| Myyydril cave door, Dead Forest | 12648959 | POB dungeons, Myyydril Caverns cell `hall1` (-4, -4, -12). A cave door placed in `hall1` leads back to (-242, 38, 302). |

- **Avatar Platform**: the other building in `kashyyyk_pob_dungeons`. It has no way in; live reached it by a quest
  shuttle.
- **Creatures**: 2 or 3 per zone, placed by the same screenplay (respawn 5 min):
  - Dead Forest: webweavers, a minstyngar
  - Hunting grounds: uller, bantha, mouf
  - Rryatt Trail: wallugas, a kkorrwrot
  - North dungeons: Trandoshan slavers and a slavemaster (stock templates)
  - South dungeons: kkorrwrot, katarn
  - Myyydril Caverns: minstyngar in `hall3` and `hall6`
- **Not ported**: Stardust's hunting licence check, its space-dungeon copies, and all quests and NPCs.

### Heights

- **Canopy.** Same cause as on `kashyyyk_main`: the floor test from the sky takes the first floor down, which under
  the wroshyr trees is the canopy (z 104-154 at the gates, terrain 15-24). The canopy has branches at every height,
  so "the highest floor under a limit" still lands on a branch (75.8 and 84.9 in a first try); the rule lands on
  the ground instead. The `/teleport` rule (12-10) only covers `/teleport`.
  - The six instance zone tables set `floorMaxAboveGround = 60` (see "C++ changes").
  - Arrivals into the instance zones and all outdoor spawns now take their height from `getWorldFloor`. Gate
    arrivals: north dungeons 20.0, south dungeons 15.5, hunting grounds (second gate) 23.9, all on the terrain
    (before: 110.8, 104.0, 153.6).
  - Arrivals into `kashyyyk_main` keep written-out heights: `kashyyyk_main` has no `floorMaxAboveGround`. Setting
    it there **(suggested)** would also fix AI paths and spawns under the trees, but Kachirho's raised platforms have
    not been checked against the 60 m limit.
- **Rryatt Trail.** Fixed with the bitmaps (see "Known problems"): `/teleport` and the gate land on the trail
  (170.6, 168.2, 171.8), and creatures stand on terrain there. The area east of the trail (`lvl_3`) is terrain at
  -10 with large `rryatt_lvl2_*` meshes standing in it; they look like backdrop and were not checked for floors.

### Enable (owner/coordinator)

**Not on live yet (12-11):** live runs the 834ee2910a C++, which has no `floorMaxAboveGround`. Without it,
arrivals and spawns in the instance zones land on the tree canopy. Do not switch the instance zones on live
until that C++ (commit b6541c3b11) is deployed. `kashyyyk.tre` f67b9cc7 (Rryatt bitmaps) is already on the
server.

Per zone, two lines. Leave a zone out to drop it.

- `bin/conf/config-local.lua`: `table.insert(Core3.ZonesEnabled, "<zone>")`
- `ExtraPlanets` in `bin/scripts/managers/planet/planet_manager.lua`: `"<zone>",`

Kashyyyk's main zone must be on too. The south dungeons need `kashyyyk_hunting`, and the Myyydril Caverns need
`kashyyyk_dead_forest`, because those are their ways in.

To drop all of them, also remove the `kashyyyk_instances.lua` include line in
`custom_scripts/screenplays/screenplays.lua`. With no instance zone enabled, that screenplay does nothing.

### Tests (sandbox nge-planets, all six zones on)

Six scenarios in `DevKit/scenarios/planets/`, each 4/4:
`kashyyyk-dead-forest`, `kashyyyk-hunting`, `kashyyyk-rryatt`, `kashyyyk-north-dungeons`,
`kashyyyk-south-dungeons`, `kashyyyk-myyydril`. Two more (12-11): `kashyyyk-rryatt-floor` (5/5: `/teleport` onto
the trail lands at 168-172) and `kashyyyk-canopy` (9/9: three gate arrivals on the ground, checked with
`/dumpZoneInformation`).

- Each one goes in through the gate, checks the zone's creature is there, and comes back out through the exit.
- All six zones load cleanly:
  - core3.log: "Loaded 1 total regions"
  - snapshots load in full: dead forest 2,010, hunting 1,880, Rryatt 1,709, north 502, south 373, POB 134
  - no new errors. The one ERROR line, `unknown appearance type SPRT`, was already in every earlier log of this
    sandbox.

### Server load (idle, nobody in the zones)

Sandbox core3 process, measured 45 s after the server was ready, CPU over 90 s, RSS at the end. Baseline is the
sandbox's usual stack: Kashyyyk main, Mustafar, Zeltros, the stock planets and space.

| Zones added | RSS | Idle CPU (one core) | Threads |
|---|---|---|---|
| none (baseline) | 4,902 MB | 0.46 % | 82 |
| kashyyyk_dead_forest | +58 MB | 0.48 % | +1 |
| kashyyyk_hunting | +39 MB | 0.44 % | +1 |
| kashyyyk_north_dungeons | +61 MB | 0.44 % | +1 |
| kashyyyk_south_dungeons | +66 MB | 0.44 % | +1 |
| kashyyyk_pob_dungeons | +91 MB | 0.43 % | +1 |
| kashyyyk_rryatt_trail | +56 MB | 0.43 % | +1 |
| all six | +351 MB | 2.30 % | +6 |

- **Each zone costs about 40-90 MB and no measurable idle CPU.** Most of the memory is the terrain and snapshot.
- The all-six run was measured right after the six scenarios had just run there, so its CPU is not idle.
- On the owner's machine 351 MB is small next to the 4.9 GB baseline. Loading zones on demand is not worth it yet;
  Core3 has no unload path for a zone, so it would be new C++.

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
3. **Instance zones**: built as separate zones, switched off (see "Instance zones" below). Next: their own
   wildlife and NPCs, and the quests that use them.
4. **Weather table, `activeZones` resources and `CitiesAllowed` row**, when wanted.
5. **Check in the real client** that a GM teleport lands on the ground among the trees, and that the starport
   arrival (travel point height 18) is on the pad.
