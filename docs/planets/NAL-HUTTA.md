# Nal Hutta

Status 2026-12-11: **ported and tested in a sandbox; switched off** (commented in `config.lua`, not in
`ExtraPlanets`) until the owner installs the two TREs. Zone name `hutta` (the MTG terrain's name). Deploy steps:
[DEPLOY-PLANETS.md](DEPLOY-PLANETS.md), "Phase 4 (Nal Hutta)". Recipe: [ADDING-A-PLANET.md](ADDING-A-PLANET.md).
#3 in [NEXT-PLANETS.md](NEXT-PLANETS.md).

## What it is

The Hutt homeworld: a 16 km swamp of channels and pools, drier ground to the south, heights around 80 m.

- **Terrain, snapshot, environment, client regions**: MTG's `mtg_planets.tre` in the Reference Library (`swg tre
  harvest` into `DevKit/mods/hutta`). PTAT 0014; all 70 referenced files present.
  - The environment table named a music file that exists nowhere (`sound/mus_hutta_ambient.snd`); it now plays
    Yavin IV's stock `sound/music_ambience_swamp.snd`.
  - `string/en/hutta_region_names.stf` did not exist; written for the four region names (Bilbousa, Nal Hutta,
    Abandoned Spice Mine, The Eastern Grime).
- **Snapshot** (`snapshot/hutta.ws`, 281 objects, ids 390000001–390000291, no clash with the stock snapshots or the
  other new planets; all 33 templates exist on client and server): **Bilbousa** around -760,1600, a walled
  Tatooine-style city (starport, cantina, bank, cloning, hotel, Jabba's palace, four palace towers, slave quarters,
  merchant tents, 70 green street lamps).
- **Map picture**: drawn from the terrain (`swg tre planet map hutta`).
- **Galaxy map**: button at 340,115 (between Talus and Yavin IV). No Nal Hutta sphere exists; `ui_planet_sel_hutt`
  is the stock Dathomir sphere renamed (same-length rename inside the three IFFs) with its texture recoloured to a
  murky olive.

## Server side (SWGEmu-Solo)

| File | What |
|---|---|
| `bin/scripts/managers/planet/extra/hutta.lua` | `Bilbousa Starport` -788.0,1776.3 (landing range 6), interplanetary; weather on, GCW on |
| `bin/scripts/managers/planet/hutta_regions.lua` | Bilbousa (800 m, no spawns, no building), two named spots, world spawner |
| `bin/scripts/screenplays/cities/hutta.lua` | `BilbousaCityScreenPlay`: 226 NPCs and 105 objects (bounty terminals, ten bazaar terminals, walls, lamps, cantina furniture) |
| `bin/scripts/custom_scripts/mobile/hutta/` | 20 mobiles, 16 lairs, `hutta_world`, `hutta_destroy_missions` |
| `weather_manager.lua`, `city_manager.lua` | `hutta` weather (cloudy, changeable); `CitiesAllowed` row, zeros |
| `resource_manager.lua`, `mission/mission_manager.lua`, `fishing_manager.lua` | `hutta` joins the resource zones, bounty target zones and fishing (Yavin IV's colour), each only when `hutta` is in `ZonesEnabled`. Not in the GCW crackdown scan list (Hutt space) |
| `custom_scripts/mobile/serverobjects.lua`, `screenplays/screenplays.lua` | includes (harmless while the zone is off) |
| `bin/conf/config.lua` | commented `--"hutta",` and `--"planets_registry_hutta.tre", "hutta.tre",` |

Travel point: the stock Tatooine starports (Mos Eisley, Bestine, Mos Espa) all put theirs at (21.0, 18.7) in the
building's frame; Bilbousa's is that offset turned with its building (28 m from the shuttle, like every
Corellia/Naboo/Tatooine-style starport). Stardust 3 has it 7 m away.

## Content from Stardust 3

**Stardust 3** (AGPL-3.0 Core3 fork) has a Nal Hutta built on the same MTG snapshot, so its city screenplay's cell
ids match ours. Adapted, with credit in each file:

- `screenplays/cities/hutta_bilbousa_city.lua` → `screenplays/cities/hutta.lua`. Left out: Dengar and three
  informant NPCs (no such templates here) and an unused active-area block.
- 18 mobiles from `mobile/hutta/` and 2 from `mobile/tatooine/` (`hutt_enforcer`, `hutt_compound_guard`, given
  custom names because our client has no strings for them). Changes:
  - `hutta_slime_pod`'s look (`hutta_slime_pod.iff`, not in our client) → `gnort_hue.iff`; `hutt_battle_droid`'s
    (`som/cww8_battle_droid.iff`) → `battle_droid.iff`.
  - Five old-format templates (`weapons = {}`, `attacks = {...}`) converted to `primaryWeapon`/`primaryAttacks`.
- Lairs and the world spawner. **Left out of `hutta_world`** (owner question below): the six Dantooine
  force-sensitive lairs (levels 75–119), the dragonsnake (level 215), the xuuva (level 100) and the chemilizard
  (broken stats: level 27 with 60,080 HAM; look not in our client). Kept: 7 creature packs, 4 creature lairs, 5 NPC
  groups (pirates, spice smugglers, the cartel, a Weequay gang, Evocii refugees) and 4 stock Jabba camps.
- Destroy missions: the 4 creature lairs and the 4 Jabba camps (Stardust's `*_mission` banner lairs are not ported).

| Wildlife | Look | Level |
|---|---|---|
| navora frog | chuba | 5 |
| slime pod | gnort | 6 |
| marsh spider | hermit spider | 7 |
| bog rodent | stintaril | 8 |
| whirlbat | gackle bat | 10 |
| anooba | langlatch | 14 |
| akk dog | voritor lizard | 22 |

Townsfolk in Bilbousa include Zirta Besadii and Gardulla the Hutt (non-combat), a slave auctioneer, Hutt enforcers,
Gamorrean guards, Twi'lek slaves, patrons in the cantina, Bossk and IG-88 at the bounty terminals.

## Native resources (optional, gated)

`python mods/resource_natives.py state/resource-natives-hutta/resource_tree.iff zeltros:Zeltros kashyyyk_main:Kashyyykian mustafar:Mustafarian hoth:Hothian chandrila:Chandrilan hutta:Huttese --base state/resource-natives-chandrila/resource_tree.iff`
adds 45 `<type>_hutta` rows (INDEX 1425–1469) on top of the phase-3 natives file, whose 950 rows stay exactly as
they are. md5 `7b1449cc8b3caecd616d45ff5f72dad3`.

## TREs

| TRE | md5 | what |
|---|---|---|
| `DevKit/mods/hutta/hutta.tre` | `e84a08ec8bf4687d1efbe67edf78d95e` | terrain, snapshot, environment, regions, region names, map picture (8 files) |
| `DevKit/mods/planets_registry_hutta/planets_registry_hutta.tre` | `b7b1822a7f95f33ad4d368f4dba7a085` | the phase-3 registry plus Nal Hutta, and the `space_kashyyyk` = "Kashyyyk System" name for the optional space zone (46 files) |

`planets_registry_hutta` is a copy of `planets_registry_chandrila` (phase 3, md5 `980a007a1b59a0478660cfe510a52401`,
left untouched) with Nal Hutta registered (fares 1,500 to and from Corellia, Naboo and Tatooine), its sphere, and
`datatables/loading/hutta.iff`. It mounts **above** `planets_registry_chandrila.tre`. `swg tre whatif` over all ten
planet TREs: 0 CRC rows lost, `planets_registry_hutta.tre` wins the CRC table. Preview:
`DevKit/state/galaxy-map/planets_registry_hutta.png`.

Rebuild:

```
export SWG_ACTOR=claude
swg tre planet map hutta
swg tre planet register planets_registry_hutta --planet hutta --name "Nal Hutta" --like naboo \
    --fare corellia=1500 --fare naboo=1500 --fare tatooine=1500 --at 340,115 --map-size 0
# sphere files (ui_planet_sel_hutt.*) as above; waypoint_planets.iff row hutta and the DataSource Hutta in
# ui_ticketpurchase.inc -> appearance/ui_planet_sel_hutt.apt
python mods/merge_top.py planets_registry_hutta hutta planets_registry_chandrila
# planet_n.stf: space_kashyyyk = Kashyyyk System (for the optional space zone; written with swgkit.formats.write_stf)
swg tre build mods/hutta/files -o mods/hutta/hutta.tre
swg tre build mods/planets_registry_hutta/files -o mods/planets_registry_hutta/planets_registry_hutta.tre
python mods/galaxy_map_preview.py planets_registry_hutta
```

## Tested (sandbox `planets-rehearsal`)

2026-12-11, phases 1, 1b, 2, 3 and 4 on, core3 with the planet C++ and `floorCollisionRange`:

- Boot: `Ground Zone: Hutta deployed`, 281 snapshot objects, fares to 16 planets, no new Lua or template errors;
  with the Hutta natives file, `NativePool updating: Spawned 42`.
- `planets/hutta-arrive`: zone in at Bilbousa Starport; shuttle, ticket collector, travel terminal inside the
  starport, cloning and bank terminals, Hutt enforcers in the streets, Gamorrean guards inside the Hutt palace
  compound (they stand in its cells, so the check teleports in), world-spawner wildlife or gangs in the swamp.
- `planets/hutta-travel`: a ticket Naboo (Keren) to Nal Hutta, the shuttle ride and landing at Bilbousa Starport, a
  ticket Nal Hutta to Tatooine, and no route Nal Hutta to Lok (fare table).
- Both inside `planets/all`: 189/189 (01:50). `swg tre whatif` over the ten planet TREs: 0 CRC rows lost,
  `planets_registry_hutta.tre` wins the CRC table.
- Galaxy map preview `DevKit/state/galaxy-map/planets_registry_hutta.png`: 16 buttons inside the frame.

## Owner questions

- **Fares**: 1,500 to and from Corellia, Naboo and Tatooine are placeholders.
- **High-level spawns**: Stardust also spawns Dantooine force-sensitive lairs (75–119), a level-215 dragonsnake and a
  level-100 xuuva in the swamp. Left out; say if Nal Hutta should have a high-level zone.
- **GCW**: Hutt space is kept out of the Imperial crackdown scans; GCW itself is on (as Stardust).
- **Player cities**: none for now.
- **Sphere**: a recoloured Dathomir; a hand-made Nal Hutta texture would look better.
