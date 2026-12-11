# Next planets: what we can add after Zeltros, Kashyyyk and Mustafar

Survey dated 2026-12-10 (Claude, research only; nothing built or installed). Goal 7. The recipe is
[ADDING-A-PLANET.md](ADDING-A-PLANET.md).

How this was checked: `swg tre find "terrain/*.trn"` and `"snapshot/*.ws"` in the client and library views, then a
scratch script on swgkit (`terrain.py`, `planets.Snapshot`, `server_template_paths`). For each terrain it read the
PTAT version, map size, every file the terrain names (are they in the client or only in the library), sample heights,
and for each snapshot the object count, templates missing on client or server, and ids that collide with stock.
Stardust 3 was read on GitHub (file tree and `planet_manager.lua`); the `SWG Stardust` folder on disk is empty.

Key: **C** = in our client TREs, **L** = only in the library (MTG or SWG Source), **-** = nowhere.

## 1. Planets with real assets (MTG library, Ghosts client)

All terrains below are PTAT 0014: Core3, the pre-CU client and our `terrain.py` read them. All are 16 km.

| Planet | Terrain refs missing | Snapshot | Snapshot templates | Client extras (env / clientregion / region names / ui_map) | Server Lua we can take | Size | Fit |
|---|---|---|---|---|---|---|---|
| **Hoth** (`mtg_planets`) | 0 (4 L-only, harvest) | 94 objects: outpost starport, cloning facility, 4 ice caves, warehouse | 1 L-only (`frozen_tauntaun`) | L / L / L / L | Ghosts: 1 travel point, 7 lairs (tauntaun, wampa), Echo Base screenplays (commented out). Stardust: 88 Hoth object files. MTG: stub regions | S-M | Very high |
| **Chandrila** (`mtg_planets`) | 0 | 748 objects, 43 buildings (Corellia-style city) | all present, no id clash | L / L / L / - | Stardust: Hanna City Spaceport and Nayli Outpost travel points, 3 badge areas, regions, 28 mobile files, bestiary doc. Ghosts: 97 lairs (stock Talus/Rori reused), 13 city screenplays | S | High |
| **Coruscant** (`mtg_planets`) | 0 (flat terrain, height 0 everywhere) | 748 objects, 32 buildings (Corellia skyscrapers) | 1 L-only (`diner_no_planet_restriction`) | L / L / - / - | Stardust: 9 travel points, `jtlLaunchPoint` space_coruscant, 42 screenplay and 183 object files (Senate session). Ghosts: 5 points, city only | M-L | Very high |
| **Moraband / Korriban** (`mtg_planets`) | 0 | 189 objects: Massassi-style temples, outpost starport, Imperial base | all present | L / - / - / - | Stardust: Archaeological Outpost travel point, 2 badges, 41 mobile files. Ghosts: renamed it Korriban, temples, tomb interiors, boss ladder, 17 lairs | M | High |
| **Nal Hutta** (`hutta`, `mtg_planets`) | 0 | 281 objects: Jabba palace tower, slave quarters, Tatooine fillers | all present | L / L / - / - | Stardust: Bilbousa Starport, a badge, 45 mobile files, bestiary doc. Ghosts: city only | M | High |
| **Taanab** (stock 39 KB; MTG 62 KB) | 8 (flora/rocks, from stock dev builds) | MTG: 672 objects, Naboo/Tatooine fillers, outpost starport | all present, **17 ids clash with stock** | C / L / L / C (but stock `ui_map_taanab.dds` is 0 bytes) | Ghosts: 2 travel points, 43 lairs, 9 screenplays (cave, mine, farms) | M | Medium-high |
| **Jakku** (`mtg_planets`) | 0 | 299 objects, Tatooine buildings | all present | L / L / - / - | Ghosts: 146 lairs (stock Tatooine reused) | S | Low (sequel era; a second Tatooine) |
| **Kaas** (`mtg_planets`) | 0 | 538 objects, ruined Naboo city | **35 missing on client, 4 of them nowhere** | L / L / L / L | Ghosts: 15 dark Jedi lairs, 10 POI screenplays. Stardust: regions, 37 mobile files | M-L | Low (Old Republic / SWTOR) |
| **Mandalore** (`mtg_planets`) | 0 | 1,250 objects, **393 ids clash with Dantooine** | all present | L / L / L / L | Ghosts: 7 points, 5 screenplays | L | Good name, but see note |
| **Geonosis** (Ghosts client only) | not checked | 1.5 KB (almost empty) | - | ui_map in `patch_zzz_03` | Ghosts: 12 lairs (spiders, droids) | M | High, but provenance unclear |

Notes:
- **Mandalore's terrain is Dantooine's, byte for byte**, and its snapshot reuses Dantooine ids. It is a renamed
  Dantooine, not a new planet.
- **Kaas**: our IFF reader stops at 4 stray bytes (offset 68,822), so `terrain.py` cannot read it, and `planet check`
  would fail. Ghosts runs it, so the client and Core3 may tolerate it; needs checking before any work.
- Ghosts' **Korriban** is MTG Moraband renamed; Ghosts' **Nar Shaddaa** is MTG Coruscant renamed (deep dive 04).
  Neither is a separate option.
- **dungeon2** (MTG) is not a planet: its terrain is a copy of `dungeon1`, and its 419 objects are instance
  interiors (Echo Base, Exar Kun tomb, IG-88 factory, Old Republic facility, NPE station), 19 of 20 templates
  L-only. Useful later as the instance zone for Hoth or Mustafar dungeons.
- MTG snapshots carry their own ids. Hoth, Chandrila, Coruscant, Moraband, Hutta, Jakku and Kaas do not clash with
  stock or with each other; still re-check against Zeltros, Kashyyyk and Mustafar with `swg tre planet check`.
- Terrain shape (33 x 33 sample, `terrain.py`): Hoth 0-278 m, Chandrila -100-700 m, Moraband 12-93 m, Hutta
  73-156 m (water at 75), Coruscant flat 0 (a city plate; buildings are the skyline).

## 2. Stardust 3 planets without assets

Stardust 3 (AGPL-3.0 Core3 fork) has server Lua for **Alderaan** (Aldera City, 3 travel points, 46 mobile and 33
object files), **Mortis**, **Elysium** (two zones), **Lothal**, **Florrum** and **Ord Mantell** (screenplays only).
Their repo has no `.trn` or `.ws` files (only `bin/terrain/test_terrain.trn`); the client assets ship with their
unreleased launcher. Our library and SWG Source have **no terrain for any of them** (only Ord Mantell planet-select
models and TCG items). Not possible now unless the terrain is built from scratch (L+, a new terrain-editing job).
Their Chandrila, Coruscant, Moraband, Hutta and Kaas Lua fits the MTG terrains above (same travel coordinates as
Ghosts' Chandrila), so it is the best server-side source for those.

## 3. Stock terrains in our client that no planet uses

All in `data_other_00.tre` (SOE dev and test maps). None has a snapshot, client region or map, except as noted.

| Terrain | PTAT | Map | Size | What it is | Missing refs |
|---|---|---|---|---|---|
| `taanab` | 0014 | 16 km | 39 KB | Cut planet; has `terrain/environment/taanab.iff` | 8 flora |
| `endor_asommers` | 0013 | 16 km | 44 KB | Dev copy of Endor | 2 |
| `cinco_city_test_m5` | 0013 | 16 km | 106 KB | City test map | 22 flora |
| `otoh_gunga` | 0013 | 32 km | 12 KB | Underwater Gungan test | 19 of 19 (coral) |
| `09`, `10`, `11` | 0014 | 4 km | 67-80 KB | Test maps; 10 and 11 place creature and NPC models as flora | 0 / 16 / 274 |
| `test_wearables` | 0014 | 4 km | 147 KB | Clothing showroom | 1,506 |
| `simple`, `umbra`, `character_farm`, `rivertest`, `floratest`, `watertabletest`, `runtimerules`, `godclient_test`, `creature_test` | mostly 0013 | 4-16 km | 1-14 KB | Flat or near-empty test maps (`simple` and `godclient_test` have `planet_n` names; `creature_test` is already a Core3 zone) | 0-1 |

Only Taanab is a planet. The rest could serve as empty instance zones (an arena, a GM event stage) but are not
worth registering as planets.

SWG Source also has `adventure1`, `adventure2`, `tuskan_raid_encounter` and `terrain_test`: PTAT **0015**, so Core3
and our client cannot read them (no 0014 copy exists, unlike Kashyyyk and Mustafar), and they have no snapshots.
They are NGE instance maps, not planets. Skip.

## 4. Licence and provenance

- **MTG terrains and snapshots** (Hoth, Chandrila, Coruscant, Moraband, Hutta, Jakku, Kaas, Mandalore, dungeon2):
  community-made on SOE assets, distributed in the MTG client. Same standing as our Kashyyyk and Mustafar terrains.
  Use as a library (harvest into a planet mod), never mount `mtg_planets.tre` wholesale.
- **Taanab and the test maps**: SOE stock assets already in our client.
- **Stardust 3 and SWG Ghosts Lua**: both AGPL-3.0 Core3 forks, like ours. Take data and patterns (travel points,
  region circles, spawn lists) with credit, as for Kashyyyk and Mustafar. Stardust's content is retuned for 14 BBY:
  skip timeline edits.
- **Ghosts client files** (Geonosis): no stated origin; the owner asked for Ghosts to be read only. Ask before
  harvesting.

## 5. Ranking

1. **Hoth.** Iconic, assets complete and readable, starport already in the snapshot (travel comes with the
   building), only one template and four terrain files to harvest. Creatures (tauntaun, wampa) exist in Ghosts'
   lists. Echo Base interior exists in the library (dungeon2) for later. S-M.
2. **Chandrila.** The cheapest full planet: city, no missing templates, no id clash, and Stardust has the travel
   points and a bestiary. Fits the Core worlds. S.
3. **Nal Hutta.** All assets present, a clear identity (Hutt space, smugglers), Stardust has travel, a badge and
   creatures. Needs a planet map and region names. M.
4. **Moraband (as Korriban, or under its own name).** Assets present; Sith tombs give a strong dungeon theme;
   Ghosts and Stardust both have content to learn from. Temples are reused Yavin buildings. M.
5. **Coruscant.** Highest appeal, but the MTG version is a flat plate of Corellia skyscrapers; making it feel like
   Coruscant is a large build. Stardust's districts and Senate session help. M-L.
6. **Taanab.** Canon and partly stock (environment table, our client already has the terrain), but the stock map
   texture is empty, 8 flora files are missing and the MTG snapshot needs new ids. M.
7. **Jakku.** Cheap (S) but a second Tatooine from the sequel era. Only if a desert remix is wanted.
8. **Geonosis.** Good fit, but Ghosts-only assets of unclear origin and an empty snapshot. Owner's call.
9. **Kaas.** Needs the IFF reader issue solved and 35 templates found; Old Republic setting. M-L.
10. **Mandalore.** Renamed Dantooine with clashing ids; a real Mandalore means a new terrain. L.
11. **Not possible now:** Alderaan, Mortis, Elysium, Lothal, Florrum, Ord Mantell (no terrain anywhere), SWG Source
    0015 maps, stock test terrains.

Suggested order of work: Hoth and Chandrila together (both follow the Zeltros recipe closely), then Nal Hutta.
Each new planet goes into `planets_registry` (galaxy map spot still free: 80,405; more spots will need a new layout).
