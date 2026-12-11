# Adding a planet to Core3 and the client

Written 2026-12-10 while registering Zeltros ([ZELTROS.md](ZELTROS.md)). Kashyyyk and Mustafar are the next two.
This covers every registration point we found, on the server and the client, and the DevKit commands that do the
client side. Sources: the Core3 code in this checkout, the ninja client reconstruction
(`ClientBuild/swg-ninja-client/src`, which matches SWGEmu.exe), and how SWG Ghosts added Nar Shaddaa
(`Reference Library/ghosts-deep-dive/03-world-content.md`).

## How Core3 finds a planet

Core3 is data-driven: the zone name (`zeltros`) is the file stem everywhere. Nothing in C++ lists the planets that
matter for loading a zone, so a new planet needs **no C++ change**. (`src/terrain/Terrain.h` has a planet name
table, but nothing calls it.)

| Reads | When | Source |
|---|---|---|
| `terrain/<zone>.trn` (and every file it references) | zone start | `PlanetManager.idl`, `TerrainManager` |
| `snapshot/<zone>.ws` | zone start (optional: no file, no buildings) | `PlanetManagerImplementation::loadSnapshotObjects` |
| Lua global `<zone>` in `scripts/managers/planet/planet_manager.lua` | zone start | travel points, `planetObjects`, badges, nav areas, `jtlLaunchPoint` |
| `scripts/managers/planet/<zone>_regions.lua`, global `<zone>_regions` | zone start | cities, no-build areas, spawn areas |
| `datatables/travel/travel.iff` | zone start | fares (`loadTravelFares`) |
| `datatables/clientpoi/clientpoi.iff` | zone start | planet map points |
| Lua global `<zone>` in `scripts/managers/weather_manager.lua` | zone start | missing: "ERROR in Lua config. Loading default values." |
| `CitiesAllowed` row in `scripts/managers/city_manager.lua` | placing a city | **missing row: reads past an empty list** when a city hall goes down |

Hardcoded lists that do **not** stop a planet from working but leave it out of a feature:
`AuctionManagerImplementation` (frontier planets, around line 1795), `ResourceManager::loadDefaultConfig` (only
used when the Lua fails), `RequestSetStatMigrationDataCommand`, and `FrsManager` (yavin4). Lua lists:
`resource_manager.lua` `activeZones`, `mission/mission_manager.lua` `bh_target_zones`, `fishing_manager.lua`
`fishColors`, `gcw_manager.lua` `crackdownPlanetsWithWildScans`, `space_manager.lua` / `jtlLaunchPoint`.
Do not add a planet to `activeZones` before the resource tree has native resources for it.

### Traps

- **Every snapshot object template must exist on the server and the client.** Core3 dereferences a null template
  when the server does not know one (crash at zone start). The client does the same (`WorldSnapshot.cpp`). The
  client also skips a building whose portal layout CRC differs from the snapshot's. `swg tre planet check`
  finds all three.
- A snapshot object id that already exists is skipped silently. Keep new ids clear of every other snapshot
  (the check does this too).
- Travel fares: Core3 reads only the upper triangle of `travel.iff` (row i, columns j ≥ i). A missing fare is 0,
  which `/purchaseTicket` reports as "Invalid travel route specified." Interplanetary travel also needs
  `interplanetaryTravelAllowed = 1` at **both** ends.
- **Planet names with an underscore** (`kashyyyk_main`): the client sends `/purchaseTicket` with spaces in point
  names turned into `_` but planet names as they are. Stock `PurchaseTicketCommand` replaced `_` in the planet
  names too, so tickets to or from such a planet failed silently. Fixed 2026-12-10 (only the point names are
  converted; scenario `planets/underscore-planet-ticket`). The live server needs a core3 rebuild for it.
- **Planet lists in other managers** (resources, bounty targets, fishing, GCW crackdowns): add the planet behind
  `dofile("scripts/managers/planet/zones_enabled.lua")` and `if ZoneEnabledInConfig("<zone>") then ... end`. The
  helper reads `ZonesEnabled` from `conf/config.lua` and `conf/config-local.lua`, so a switched-off planet stays out
  of these lists. A planet in `activeZones` without being enabled would get resources nobody can reach.
- The server's template list loads in one pass: an error in one mod's include (for example templates whose
  `shared_` files are missing because the TRE is not installed) stops the load there. Keep a planet's include line
  switched off until its TRE is in `TreFiles`.

## Server checklist

1. **TRE** with terrain, snapshot, travel table and object templates; put it first in `TreFiles`
   (`bin/conf/config.lua`). See "Client" below: the same TRE serves both sides.
2. **`ZonesEnabled`**: add the zone name (`bin/conf/config.lua`).
3. **Planet table**: `bin/scripts/managers/planet/extra/<zone>.lua` defines the global `<zone>` table (copy
   `extra/zeltros.lua`), and one line in `ExtraPlanets` at the end of `planet_manager.lua` loads it. Contents:
   - `planetTravelPoints`: `{name, x, z, y, interplanetaryTravelAllowed, incomingTravelAllowed, landingRange}`.
     x/y is where arriving players stand. The point must be **within 128 m of a shuttle**: shuttles link to the
     nearest point when they spawn (`ScheduleShuttleTask`). Starports use `landingRange = 6`, shuttleports 3.
   - `planetObjects` (terminals etc. that are not in the snapshot), `badgeAreas`, `navAreas`, optional
     `jtlLaunchPoint = {"space_<x>", x, z, y}`.
4. **Regions**: `bin/scripts/managers/planet/<zone>_regions.lua` with the global `<zone>_regions` (no-build
   edges, `CITY` regions named `@<stf>:<key>` so the client shows the city name, POI no-spawn areas, spawn areas).
5. **Weather**: a `<zone>` table in `weather_manager.lua`.
6. **Cities**: a row in `CitiesAllowed` (`city_manager.lua`); `{0, 0, 0, 0, 0}` means no player cities.
7. **Life** (optional): spawn areas in the regions file need a `<zone>_world` group
   (`bin/scripts/mobile/spawn/<zone>/`, included from `mobile/spawn/serverobjects.lua`) and, for destroy missions,
   `<zone>_destroy_missions` (`spawn/destroy_mission/`). Town NPCs come from a `CityScreenPlay`
   (`screenplays/cities/`) whose `start()` checks `isZoneEnabled`. Resources, bounty targets, fishing and GCW
   crackdowns: see "Planet lists" above. Deliver and escort missions need NPC spawn points in
   `mission_npc_spawn_points.lua`, which the server writes; do not edit it.
8. **Object templates** for any new objects (buildings, flora): `bin/scripts/custom_scripts/object/<mod>/` plus
   its include line in `custom_scripts/object/serverobjects.lua` (`swg tre install-mod <mod> --yes`; it also
   switches on an include that ships commented out).

### Shuttles, ticket collectors and travel terminals

Nothing to script. The stock port buildings carry them as child objects in their server templates:
`object/building/naboo/shuttleport_naboo.lua` (terminal, collector, `player_shuttle`), `starport_naboo.lua`
(4 terminals inside cell 4, collector, `player_transport`), `military/outpost_starport.lua` (terminal in cell 1,
collector, transport). A snapshot that places one of these buildings gets a working port, as long as a travel point
sits within 128 m of its shuttle. Custom port buildings would need the same `childObjects`.

## Native resources (planet-specific)

Each stock planet has its own spawn of 42 native types (`nativepoolincludes` in `resource_manager.lua`:
`bone_avian_naboo`, `wood_deciduous_naboo`, ...). A new planet in `activeZones` without them logs
`Couldn't spawn resource type in NativePool: <type>_<zone>` for each type, and creature harvesting there says
"cannot locate a current spawn". The rows live in `datatables/resource/resource_tree.iff`, which client and
server both read.

**Adding rows is safe; it is not a renumbering.** Checked 2026-12-10:

- The server (`ResourceTree::buildTreeFromClient`) never reads column 0 (INDEX). It builds the class tree from
  **row order**: each row fills only the class column of its own level and takes its parent classes from the rows
  above it. Nodes are matched by class name.
- INDEX is a label, not a position: the stock table has values up to 950 out of order (`bone_horn_ground` is 913
  mid-table) and even duplicates. SOE added Kaas and Hoth natives in NGE the same way: rows at the end of each
  type's planet group, with new indexes 1018-1120.
- Saved resource spawns store their class names as strings (`spawnClasses`, `stfSpawnClasses`), and the server
  sends the client the type name (`ResourceContainerObjectMessage6`). Nothing stores an index.
- Appending rows at the **end** of the table would be wrong: they would inherit the last row's parents (energy).
  They have to go at the end of their own group.

`DevKit/mods/resource_natives.py` builds the table: a `<type>_<zone>` row for each Naboo native type, right after
its planet group, with INDEX from 1200, display names such as "Zeltros Avian Bones". It checks that no existing row
changes parent and that each new row has its Naboo sibling's parents. For the three planets:
`python mods/resource_natives.py <out>/datatables/resource/resource_tree.iff zeltros:Zeltros kashyyyk_main:Kashyyykian mustafar:Mustafarian`
(135 rows; md5 `4e471f0300a3f790886e252031c88bfa`).

Sandbox test (zeltros sandbox, loose file in its `bin/datatables/resource/`): `NativePool updating: Spawned 42`
and no warnings; the 15,120 existing resources loaded unchanged; after a restart 15,162 resources load and
nothing respawns. Planets rehearsal (all three planets enabled, `resource_manager.lua` adding them to `activeZones`):
`NativePool updating: Spawned 126` (42 each), no warnings.

**Not shipped yet (owner's call):** the client must load the same table or it cannot name the new resources. It
belongs in the top TRE (`planets_registry`, which already carries the other shared tables): add the file under
`mods/planets_registry/files/datatables/resource/`, rebuild that TRE, and install client and server together.
Removing the rows later would orphan the spawned natives (their class names stop resolving), so treat it as
permanent once players hold those resources. Mustafar gets the full Naboo list (seafood and milk included), as
every stock planet does.

## Client checklist

Files a new planet needs, all in one TRE (Ghosts' Nar Shaddaa patch carries the same set):

| File | What | Kit |
|---|---|---|
| `terrain/<zone>.trn` + every file it references | terrain | `planet check` lists missing references |
| `terrain/environment/<zone>.iff`, `datatables/environment/<zone>.iff` | sky, fog, music | check |
| `datatables/clientregion/<zone>.iff`, `string/en/<zone>_region_names.stf` | region names on the radar | check |
| `snapshot/<zone>.ws` | buildings and static objects | `planet snapshot` |
| `datatables/travel/travel.iff` | the ticket terminal's planet list = its columns; routes = non-zero cells | `planet register --fare` |
| `string/en/planet_n.stf` | planet name | register |
| `datatables/player/waypoint_planets.iff` | planet model for waypoints | register `--like` |
| `datatables/loading/<zone>.iff` | loading screen tips (optional) | register (copy of `general.iff`) |
| `ui/ui_ticketpurchase.inc` | galaxy map button, 3D model, label and map page of the ticket terminal | register `--at x,y` |
| `ui/ui_planet_map.inc` | datapad planet map page (else "default") | register |
| `texture/ui_map_<zone>.dds` | the map picture both pages use | register / `planet map` |
| `datatables/clientpoi/clientpoi.iff`, `string/en/clientpoi_n.stf`, `clientpoi_d.stf` | planet map points | register merges `add_to_*` files |
| `misc/object_template_crc_string_table.iff` + object templates, appearances, strings | new objects | `swg tre finish` |

The first TRE that has a file wins **the whole file**. Every shared table above (travel, planet_n, clientpoi, CRC
table, `frn_n/d.stf`, the two UI files) must be a superset of the copy it hides. `register` builds them from the
current winners. If the planet TRE goes above `nge_tcg.tre`, run `python mods/merge_top.py <mod> nge_tcg` so it
also carries every lower mod's CRC and string rows.

Galaxy map: the ticket terminal's map is 498 × 481. Stock buttons sit at Tatooine 341,366; Lok 329,412;
Rori 230,391; Naboo 190,336; Endor 23,302; Corellia 229,142; Talus 228,103; Yavin 4 412,60; Dathomir 336,42;
Dantooine 80,63. Zeltros took (405,215). Free spots: (110,200), (80,405), (440,300).

## Kit recipe

```
export SWG_ACTOR=claude                                   # or your name
swg tre planet check <mod>                                # what is missing; run again after each step
swg tre planet snapshot <mod> --write                     # rename/stand-in/drop templates the game lacks
swg tre planet register <mod> --name "Name" --like naboo \
    --fare corellia=1500 --fare naboo=1500 --at 405,215   # travel, strings, UI, map, clientpoi
python mods/merge_top.py <mod> nge_tcg                    # if it goes above nge_tcg
swg tre build mods/<mod>/files -o mods/<mod>/<mod>.tre
swg tre verify mods/<mod>/<mod>.tre --deep
swg tre whatif mods/<mod>/<mod>.tre                       # what it adds and replaces
swg tre audit
```

`snapshot` keeps the pack's original in `mods/<mod>/orig/` and always plans from it, so re-running it after a
missing template becomes available (for example the Kashyyyk mod) puts those objects back. Its report is
`mods/<mod>/snapshot-<zone>.json`.

## Testing in a sandbox (never the live server)

```
swg backup restore <backup-id> <name> --slot 3        # own ports (slot N: +100*N) and MariaDB 3399+N
```

Then, in WSL (scripts in a file, not inline): copy your changed Lua into `/opt/swgemu-sandbox/<name>/bin/scripts`,
put the TRE in a sandbox folder (the sandbox's `bin/tre` links to the live TRE folder: never write there), and add to
the sandbox's `bin/conf/config-local.lua`:

```
table.insert(Core3.ZonesEnabled, "<zone>")
table.insert(Core3.TreFiles, 1, "../../../opt/swgemu-sandbox/<name>/tre-extra/<mod>.tre")
```

(TreFiles entries are `TrePath .. "/" .. file`, so the relative path climbs out of `/home/swgemu/tre`.) Start it
with `swg backup sandbox start <name> --wait`, look for `[PlanetManager <zone>]` lines in `bin/log/core3.log`,
and run scenarios with `swg test run ... --sandbox <name>`.

Scenario tips: `/teleport x y planet z cellId` puts a tester inside a building cell (starport terminals are
inside). `/purchaseTicket <planet> <Point_Name> <planet> <Point_Name> 0` needs a travel terminal within 8 m; the
SUI "ticket_purchase_complete" is the success check. `/boardShuttle` needs the shuttle within 25 m and landed
(240 s landed per cycle, so try twice ~45 s apart). After a start, shuttles link to their travel points only
after 5 minutes (`Core3.ShuttleZoneComponent.BootDelay`); until then boarding says "Travel from this location is
unavailable at this time." Check positions with `expect` on `moved` events
("moved to X Y"): `where` steps cannot be matched.

## Install (owner)

See the planet's own page (for Zeltros: [ZELTROS.md](ZELTROS.md#install-owner)).

## Current stack (Zeltros, Kashyyyk, Mustafar)

Shared client tables (`travel.iff`, `planet_n.stf`, `waypoint_planets.iff`, the CRC table, the galaxy map and
datapad map pages, the mount tables and the shared item/name strings) come from **one top mod,
`DevKit/mods/planets_registry`**. It carries all three planets' registrations, so the three planet TREs below it
can go in any order. To add a fourth planet, register it into the registry
(`swg tre planet register planets_registry --planet <p> ...`), merge its CRC table and strings
(`python mods/merge_top.py planets_registry <p> mustafar kashyyyk zeltros nge_tcg ...`) and rebuild.

| TRE | md5 | built |
|---|---|---|
| `planets_registry.tre` | `66b82ac91bf9ca8cbde27242972d7412` | 12-10 |
| `mustafar.tre` | `bc2ea4ebed34ea094e79c02df446ef81` | 12-10 |
| `kashyyyk.tre` | `2e43c0df3fd86c806478551a0436c6af` | 12-10 |
| `zeltros.tre` | `26c839fd5d06910132d1be4e02c5404d` | 12-10 21:35 (Zeltros agent) |

Fares (`travel.iff`): Zeltros 1,500, Kashyyyk 1,750, Mustafar 2,000 to and from Corellia, Naboo and Tatooine;
100 within the planet; no other routes (so no direct hops between the three). Galaxy map buttons: Zeltros 405,215,
Kashyyyk 110,200, Mustafar 440,300.

**Client** (`swgemu_live.cfg`, both client folders), above `nge_tcg.tre` (36):

```
maxSearchPriority=40
searchTree_00_40=planets_registry.tre
searchTree_00_39=mustafar.tre
searchTree_00_38=kashyyyk.tre
searchTree_00_37=zeltros.tre
searchTree_00_36=nge_tcg.tre
...
```

**Server** `TreFiles` (`conf/config.lua`), first in the list, same order:
`"planets_registry.tre", "mustafar.tre", "kashyyyk.tre", "zeltros.tre", "nge_tcg.tre", ...`. The server needs the
registry too: it reads `travel.iff` (fares) and the CRC table from it. Then `ZonesEnabled` gets `"zeltros"`,
`"kashyyyk_main"`, `"mustafar"`; `ExtraPlanets` (`planet_manager.lua`) gets `"kashyyyk_main"` and `"mustafar"`;
`swg tre install-mod kashyyyk --yes` and `swg tre install-mod mustafar --yes` add the object templates.
Kashyyyk travel needs the underscore planet-name ticket fix (`PurchaseTicketCommand.h`).

Tested together in sandbox `nge-planets` (12-10): `swg tre whatif` of the four over the client shows 5,935 new files,
22 replaced shared tables, no problems; `swg tre planet check` 0 errors for Zeltros and Mustafar, Kashyyyk 2
(the SOE-path terrain shaders, see KASHYYYK.md).
