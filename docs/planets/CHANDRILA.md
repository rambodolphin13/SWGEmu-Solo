# Chandrila

Status 2026-12-11: **ported and tested in a sandbox; switched off** (commented in `config.lua`, not in
`ExtraPlanets`) until the owner installs the two TREs. Deploy steps: [DEPLOY-PLANETS.md](DEPLOY-PLANETS.md),
"Phase 3 (Chandrila)". Recipe: [ADDING-A-PLANET.md](ADDING-A-PLANET.md). #2 in [NEXT-PLANETS.md](NEXT-PLANETS.md).

## What it is

A 16 km Core world, zone name `chandrila`: green plains, forest, mountains around the edge, sea to the south (water
at 0), heights -100 to 700 m.

- **Terrain, snapshot, environment, region names**: MTG's `mtg_planets.tre` in the Reference Library (`swg tre
  harvest` into `DevKit/mods/chandrila`). PTAT 0014; all 81 referenced files present (MTG reuses Echo Base sky
  textures and the Life Day colour ramp; they come along).
- **Snapshot** (`snapshot/chandrila.ws`, 748 objects, ids 35791394–35792210, no clash with the 11 stock snapshots
  or with Zeltros, Kashyyyk, Mustafar and Hoth; all 120 templates exist on client and server, so no template fixes
  and no new objects):
  - **Hanna City** around 400,-2960: a Corellia-style city (starport, cantina, cloning, hospital, bank, hotel,
    salon, theater, capitol, 4 combat guilds, theater guild, skyscrapers, gardens, filler blocks).
  - **Nayli Outpost** at -5250,280: outpost starport and cloning facility.
  - A Black Sun outpost with a cloning facility at -100,4670, a Rebel hideout and a light Jedi enclave building.
- **Map picture**: not in any library, so `swg tre planet map chandrila` drew it from the terrain
  (`texture/ui_map_chandrila.dds`, 1024²).
- **Galaxy map**: button at 265,270 (just below Corellia, the first of the new free spots), with MTG's unused Taanab
  planet sphere (`ui_planet_sel_taanab`, green and brown with lakes; no Chandrila sphere exists anywhere).

## Server side (SWGEmu-Solo)

| File | What |
|---|---|
| `bin/scripts/managers/planet/extra/chandrila.lua` | `Hanna City Starport` 182.7,-2958 (landing range 6) and `Nayli Outpost` -5268.6,263.4 (3), both interplanetary; weather on, GCW on |
| `bin/scripts/managers/planet/chandrila_regions.lua` | the two towns (`@chandrila_region_names:dearic` 800 m, `nashal` 400 m: the client's own city circles), the Black Sun outpost, world spawner |
| `bin/scripts/screenplays/cities/chandrila.lua` | `ChandrilaScreenPlay`: Hanna City 59 NPCs (6 security, 33 trainers, junk dealer, 16 commoners, 3 patrols) and a 7-pair GCW garrison by the starport; Nayli Outpost 15 (2 security, 6 trainers, junk dealer, 5 commoners, a patrol). Spots generated from the snapshot and terrain: open, flat ground, level with the town |
| `bin/scripts/custom_scripts/mobile/chandrila/` | wildlife (8 creatures, 16 lairs, `chandrila_world`), `chandrila_destroy_missions`, and town security (`chandrila_security`, `chandrila_security_captain`: naboo_police's body in Corellian uniforms, faction `townsperson`) |
| `weather_manager.lua`, `city_manager.lua` | `chandrila` weather (sunny, stable); `CitiesAllowed` row, zeros |
| `resource_manager.lua`, `mission/mission_manager.lua`, `fishing_manager.lua`, `gcw_manager.lua` | `chandrila` joins the resource zones, bounty target zones, fishing (Corellia's colour) and crackdown scan lists, each only when `chandrila` is in `ZonesEnabled` |
| `custom_scripts/mobile/serverobjects.lua`, `screenplays/screenplays.lua` | includes (harmless while the zone is off) |
| `bin/conf/config.lua` | commented `--"chandrila",` and `--"planets_registry_chandrila.tre", "chandrila.tre",` |

Travel points: the stock Corellia-style starports (Coronet, Tyrena, Kor Vella, Doaba Guerfel) all put theirs at the
same offset in the building's frame (21.0, 18.7); Hanna City's is that offset turned with its building. Nayli
Outpost uses the outpost-starport offset (Dantooine's Agro Outpost, same rotation). Stardust 3 has both points
within 6 m.

Not ported from Stardust: its `hanna_city.lua` building templates (they need renamed client templates from
Stardust's own launcher files), its Hanna City screenplays (written for its own NPC set; ours are generated, as for
Zeltros), the ChandrilTech facility screenplay, and its three badge areas (badge ids 140–142, not in our badge
table).

## Wildlife

From **Stardust 3** (AGPL-3.0 Core3 fork, `bin/scripts/mobile/chandrila/`, `lair/.../chandrila/`,
`spawn/chandrila_world.lua`, `destroy_mission/chandrila_destroy_missions.lua` and `doc/chandrila_bestiary.md`),
adapted with credit in each file. Names come from Chandrila lore, art from stock pre-CU creatures, so the client
needs nothing new:

| Creature | Look | Level |
|---|---|---|
| Chandrilan squall | squall | 6 |
| fecklen | mott | 8 |
| blackback | peko-peko | 14 |
| bulabird | whisper bird | 15 |
| cairnmog | bolma | 19 |
| preepnob, silver-winged Chandrilan bird | lantern bird | 21 |
| ghorla | bol | 29 |

Each has a building-free group and a lair (16), weighted towards the low levels; the same 8 lairs give destroy
missions. None is tameable.

## Native resources (optional, gated)

`python mods/resource_natives.py state/resource-natives-chandrila/resource_tree.iff zeltros:Zeltros kashyyyk_main:Kashyyykian mustafar:Mustafarian hoth:Hothian chandrila:Chandrilan --base state/resource-natives-hoth/resource_tree.iff`
adds 45 `<type>_chandrila` rows ("Chandrilan ...", INDEX 1380–1424) on top of the phase-2 natives file, whose 905
rows stay exactly as they are. md5 `e434c5c6df2a41d6a90494c341e1c564`. Without it: 42
`Couldn't spawn resource type in NativePool: <type>_chandrila` warnings.

## TREs

| TRE | md5 | what |
|---|---|---|
| `DevKit/mods/chandrila/chandrila.tre` | `2f999851e34f86d8e89faa38dd2b4822` | terrain, snapshot, environment, regions, map picture (17 files) |
| `DevKit/mods/planets_registry_chandrila/planets_registry_chandrila.tre` | `980a007a1b59a0478660cfe510a52401` | the phase-2 registry plus Chandrila (41 files) |

`planets_registry_chandrila` is a copy of `planets_registry_hoth` (phase 2, md5 `83bec8cc922b0209e366079d63713771`,
left untouched) with Chandrila registered: `travel.iff` (fares 1,500 to and from Corellia, Naboo and Tatooine, 100
between Hanna City and Nayli Outpost), `planet_n.stf`, `waypoint_planets.iff`, the two UI files, and 5 new files
(the Taanab sphere, `datatables/loading/chandrila.iff`). It mounts **above** `planets_registry_hoth.tre`; each shared
table is a superset of phase 2's. `swg tre whatif` over all eight planet TREs: 0 CRC rows lost,
`planets_registry_chandrila.tre` wins the CRC table.

The variant also moves **Mustafar's** galaxy-map button, label and model from 440,300 to 421,300 (phase 1's
label stuck 19 px out past the map frame). The top registry's `ui_ticketpurchase.inc` is the one the client
uses, so phase 1's TRE stays as it is. The free spot 355,280 moved to 340,295 to make room.

Rebuild:

```
export SWG_ACTOR=claude
swg tre planet map chandrila                    # the map picture, from the terrain
swg tre planet register planets_registry_chandrila --planet chandrila --name Chandrila --like naboo \
    --fare corellia=1500 --fare naboo=1500 --fare tatooine=1500 --at 265,270 --map-size 0
# then point Chandrila at the Taanab sphere (copied from the library into the registry mod's files):
# waypoint_planets.iff row chandrila -> ui_planet_sel_taanab.apt, and its DataSource in ui_ticketpurchase.inc
# and in ui_ticketpurchase.inc move Mustafar inside the frame: Location 440,300 / 444,303 / 430,297
#   (button, model, label) -> 421,300 / 425,303 / 411,297
python mods/merge_top.py planets_registry_chandrila chandrila planets_registry_hoth
swg tre build mods/chandrila/files -o mods/chandrila/chandrila.tre
swg tre build mods/planets_registry_chandrila/files -o mods/planets_registry_chandrila/planets_registry_chandrila.tre
python mods/galaxy_map_preview.py               # state/galaxy-map/planets_registry_chandrila.png
```

## Tested (sandbox `planets-rehearsal`, 2026-12-11)

Phases 1 and 2 already applied, plus `733de171c0` (Kachirho and Mensix towns), then the phase-3 steps. Log:
`Ground Zone: Chandrila deployed`, `Loaded 748 client objects from world snapshot`, fares to 15 planets everywhere,
`NativePool updating: Spawned 42` (the Chandrila natives), no Lua or template errors.

- `planets/chandrila-arrive` **15/15**: both ports (shuttle, ticket collector, travel terminal, cloning terminal),
  Hanna City security, trainers and junk dealer, Nayli Outpost NPCs, wildlife (a Chandrilan squall).
- `planets/chandrila-travel` **13/13**: Keren (Naboo) -> Hanna City by shuttle, Hanna City -> Nayli Outpost by
  shuttle, tickets to Corellia and Tatooine, no route to Lok.
- Whole `planets/all` (phases 1 to 3): 166/169; the 3 misses were Zeltros shuttles away mid-cycle (19/19 alone).

## Owner questions

- **Fares**: 1,500 to and from Corellia, Naboo and Tatooine are placeholders (as Zeltros).
- **Player cities**: `CitiesAllowed` is zero for now; Chandrila has room for them.
- **Planet sphere**: the Taanab sphere stands in; if Taanab is ever ported it can share it or get a recolour.
- **Hanna City patrols** walk straight lines between their points; with no navmesh on new planets they can cut
  through a building (same as Zeltros).
