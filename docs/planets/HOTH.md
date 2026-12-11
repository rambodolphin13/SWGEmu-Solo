# Hoth

Status 2026-12-10: **ported and tested in a sandbox; switched off** (commented in `config.lua`, not in
`ExtraPlanets`) until the owner installs the two TREs. Deploy steps: [DEPLOY-PLANETS.md](DEPLOY-PLANETS.md),
"Phase 2 (Hoth)". Recipe: [ADDING-A-PLANET.md](ADDING-A-PLANET.md). Picked as #1 in [NEXT-PLANETS.md](NEXT-PLANETS.md).

## What it is

A 16 km ice world, zone name `hoth`. Flat ice plain around the outpost (height 0), hills up to 278 m, no water.

- **Terrain, snapshot, environment, region names, map picture**: MTG's `mtg_planets.tre` in the Reference Library
  (`swg tre harvest` into `DevKit/mods/hoth`). Terrain is PTAT 0014 like the stock planets; its 7 referenced files
  all come along.
- **Snapshot** (`snapshot/hoth.ws`, 94 objects, ids 6452775–6453173, no clash with the 11 stock snapshots or with
  Zeltros, Kashyyyk and Mustafar): one outpost at 0,-2000 (outpost starport, outpost cloning facility, a warehouse,
  crash debris and tents) and four ice caves north of it (-623,2292; -543,2674; -75,2969; -385,2436), two of them
  with a frozen tauntaun inside. `swg tre planet snapshot hoth` keeps all 94 (every template exists).
- **One new object**: `object/building/heroic/frozen_tauntaun.iff` (the frozen tauntaun prop). `swg tre finish`
  converted its LOD (DTLA 0008 to 0007) and wrote the server template
  (`mods/hoth/server/custom_scripts/object/hoth/`, installed with `swg tre install-mod hoth`).
  `object/building/military/shared_pirate_warehouse.iff` differs from stock in MTG; stock is kept.
- **Galaxy map**: Hoth's own planet sphere from MTG (`appearance/ui_planet_sel_hoth.apt` and its mesh, shader and
  texture) at button 80,405, the last of the four free spots (see "Galaxy map" below).

## Server side (SWGEmu-Solo)

| File | What |
|---|---|
| `bin/scripts/managers/planet/extra/hoth.lua` | planet table: one travel point, `Scavenger Starport` at 20.3,-1982.2 (where the stock outpost starports put theirs; same rotation as Dantooine's Imperial Outpost), landing range 3, interplanetary; `gcwEnabled = 0`, weather on |
| `bin/scripts/managers/planet/hoth_regions.lua` | the outpost (`@hoth_region_names:hothstarport`, 250 m, no spawns, no building), no-build circles on the four caves, world spawner everywhere else |
| `bin/scripts/managers/weather_manager.lua` | `hoth`: overcast by default, changes every ~30 min |
| `bin/scripts/managers/city_manager.lua` | `CitiesAllowed` row, zeros (no player cities) |
| `bin/scripts/managers/resource_manager.lua` | `"hoth"` joins the gated loop (resource zone only when `hoth` is in `ZonesEnabled`) |
| `bin/scripts/custom_scripts/mobile/hoth/` | tauntaun creatures, tauntaun herd and lair, the `hoth_world` spawn group |
| `bin/scripts/custom_scripts/mobile/serverobjects.lua` | includes it (templates only; harmless while the zone is off) |
| `bin/conf/config.lua` | commented `--"hoth",` in `ZonesEnabled` and `--"planets_registry_hoth.tre", "hoth.tre",` in `TreFiles` |

`ExtraPlanets` (planet_manager.lua) is **not** changed in the checkout: like Kashyyyk and Mustafar, `"hoth"` is added
at deploy time. While it is out, `extra/hoth.lua` is never loaded.

Not wired (nothing on Hoth uses them): mission terminals and destroy missions (the outpost has none), bounty target
zones, fishing (no water), GCW crackdown lists (`gcwEnabled = 0`), city NPCs (the outpost has its own terminals,
shuttle and ticket collector from the building templates; no trainers or vendors).

## Wildlife

The client has the tauntaun (`object/mobile/tauntaun_hue.iff`, stock pre-CU art) but **no wampa**, so no wampas
for now. The library has the art (`appearance/beast_wampa.sat` in MTG's appearance patches) but no
`object/mobile/shared_wampa.iff`; a wampa would need a harvest of the skeleton, meshes and animations plus a new
mobile template (`swg tre newobject`), and a check that the pre-CU client animates it (owner question below).
`hoth_world` (weights in brackets):

- new: `hoth_tauntaun_herd` (30, level 14 tauntauns, herd, no building), `hoth_tauntaun_lair` (15, a crevice lair
  with two tauntauns and a level 24 bull). Named with `customName` ("a tauntaun", "a tauntaun bull"): the stock
  `creature_names.stf` has no tauntaun row. Not tameable: the client has no tauntaun pet control device.
- stock cold-world packs: Dantooine huurtons (pack 15, stalker 10, howler lair 10, matron lair 5), graul (pack 8,
  mauler pack 5), Lok mynocks (pack 10, lair 5).

Credit: the creature list and the tauntaun level band follow **SWG Ghosts** (AGPL Core3 server, Reference Library
`source/SWGemu-Ghosts`, `mobile/hoth/`, `mobile/custom_content/spawn/hoth_world.lua`); the Lua here is ours (current
Creature format, stats from stock creatures of the same level). Ghosts' wampa, snowtrooper and Echo Base content
needs art the client does not have.

## Native resources (optional, gated)

`python mods/resource_natives.py state/resource-natives-hoth/resource_tree.iff zeltros:Zeltros kashyyyk_main:Kashyyykian mustafar:Mustafarian hoth:Hothian --base state/resource-natives/resource_tree.iff`
adds 45 `<type>_hoth` rows ("Hothian ...", INDEX 1335–1379) on top of the phase-1 natives file: the 860 rows of that
file stay exactly as they are (same order, same INDEX, same parents). md5 `041cf85cd3c3514e77e544d5d5573a33`. The
NGE tree's own Hoth rows (1063–1120, including Hoth-only types such as `steel_hoth`) are not used: the server's
native pools only ask for the 42 Naboo-style types. Without the file the server logs 42
`Couldn't spawn resource type in NativePool: <type>_hoth` warnings; with it, `NativePool updating: Spawned 42`.

## Galaxy map

The ticket terminal's galaxy map has four free spots and Hoth takes the last one (80,405). A second map page is
possible in principle (`ui_ticketpurchase.inc` is data, not code), but it is untested and the terminal has no
page switch; the simpler way to fit more planets is more buttons on the one map, which has empty space left
(for example around 150,250, 300,250 and 450,420; check against the stock buttons in ADDING-A-PLANET.md before
using them, and add them to `FREE_SPOTS` in `DevKit/swgkit/planets.py`).

## TREs

| TRE | md5 | what |
|---|---|---|
| `DevKit/mods/hoth/hoth.tre` | `80e616ec8408f209cf9908d4d4eb23ae` | terrain, snapshot, environment, regions, map picture, frozen tauntaun (36 files) |
| `DevKit/mods/planets_registry_hoth/planets_registry_hoth.tre` | `83bec8cc922b0209e366079d63713771` | the phase-1 registry plus Hoth (36 files) |

`planets_registry_hoth` is a copy of `planets_registry` (phase 1, md5 `66b82ac91bf9ca8cbde27242972d7412`, left
untouched) with Hoth registered into it: `travel.iff` (Hoth column and row), `planet_n.stf`,
`waypoint_planets.iff` (Hoth sphere), `ui_ticketpurchase.inc`, `ui_planet_map.inc`, the CRC table (+ frozen
tauntaun) and 5 new files (Hoth sphere, `datatables/loading/hoth.iff`). It is mounted **above** the phase-1
registry, and each of its shared tables is a superset of phase 1's, so phase 1 keeps working unchanged under it.
`swg tre whatif` over the whole stack: 0 CRC rows lost, `planets_registry_hoth.tre` wins the CRC table.

Rebuild (if a lower mod changes):

```
export SWG_ACTOR=claude
swg tre planet register planets_registry_hoth --planet hoth --name Hoth --like naboo \
    --fare corellia=2000 --fare naboo=2000 --fare tatooine=2000 --at 80,405 --map-size 0
# then point the Hoth rows at the Hoth sphere: waypoint_planets.iff row hoth -> ui_planet_sel_hoth.apt,
# and the Hoth DataSource in ui_ticketpurchase.inc -> appearance/ui_planet_sel_hoth.apt
python mods/merge_top.py planets_registry_hoth hoth planets_registry
swg tre build mods/planets_registry_hoth/files -o mods/planets_registry_hoth/planets_registry_hoth.tre
swg tre build mods/hoth/files -o mods/hoth/hoth.tre
```

## Tested (sandbox `planets-rehearsal`, 2026-12-10)

Phase 1 already applied (see DEPLOY-PLANETS.md), then the phase-2 steps. Log: `Ground Zone: Hoth deployed`,
`Loaded 94 client objects from world snapshot`, `Loaded travel fares to 14 planets`, `Loaded 6 total regions`,
`NativePool updating: Spawned 42` (with the natives file), no Lua or template errors.

- `planets/hoth-arrive` **7/7**: shuttle, ticket collector, cloning terminal, travel terminal, world-spawner
  wildlife (huurtons and graul within 100 m of the walk).
- A walk probe in three other places: tauntaun herds and a tauntaun crevice lair at two of them (14 tauntauns
  seen, named "a tauntaun"), huurtons, graul and huurton/bramble lairs everywhere.
- `planets/hoth-travel` **11/11**: ticket Keren Starport to Scavenger Starport, shuttle ride, landing at the
  point, tickets home to Tatooine and Corellia, Hoth to Lok refused (no route).

## Owner questions

- **Fares**: 2,000 credits to and from Corellia, Naboo and Tatooine are placeholders (same as Mustafar).
- **Wampa**: worth a harvest job (MTG `beast_wampa.sat`, new mobile template, check it animates)?
- **Echo Base**: MTG's `dungeon2` has the interior; Ghosts has (commented) screenplays. Not ported.
- **Ice caves**: their interiors are empty apart from the two frozen tauntauns. A cave spawn (mynocks, huurtons)
  would make them worth the walk.
- **Natives**: install the natives file or not (same decision as phase 1's step 7b).
