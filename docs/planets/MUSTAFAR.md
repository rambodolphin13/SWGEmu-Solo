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
- **Travel**: Mensix Mining Facility, at (-2475, 230, 1625) on the landing pad.
  - Mustafar has no starport building, so `custom_scripts/screenplays/planets/nge_planets_travel.lua` puts down
    the shuttle, ticket collector and travel terminal there. This is the pattern from SWG Ghosts.
  - Travel point data: `bin/scripts/managers/planet/extra/mustafar.lua`.
- **Regions** (`bin/scripts/managers/planet/mustafar_regions.lua`):
  - Mensix is a named no-build, no-spawn circle. The camps and ruins are circles as in Stardust 3.
  - The instance areas and the map edges are no-build and no-spawn.
  - Six wildlife areas: smoking forest, burning plains, nesting grounds, crystal flats, mining area, Berken's flow.
- **Wildlife**: placeholders from stock Lok and Yavin 4 lairs (gurk, flit, crystal snake).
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
- `planets/nge-wildlife`: a crystal snake spawned near the walking tester.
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

- **Mensix stands on a platform above lava.** The pad is at about 230; the terrain under it is about 104. Server
  floor collision does not hit the platform, so `/teleport` there lands at 104.
  - Travel arrivals use the travel point height (230), and the shuttle was placed at 230.
  - Check in the real client whether the platform shows and holds the player. If it does not, move the travel
    point onto the terrain plateau west of the pad (the cantina at -2514, 1659 is on terrain at 225).
- **The terrain names 12 files that pre-CU lacks**: 11 particle systems (`must_lava_*`, `must_steam_geyser_*`,
  `must_lightning_1`, ...) and `rock_must_scorched_tiny.apt`. They exist only in SWG Source in NGE format, so they
  were not added. The terrain shows without those effects, as on MTG. `swg tre planet check mustafar` lists them.
- **Bone file overlap.** The mod's `thm_all_humanoid_bone_skull/spine` meshes differ from Kashyyyk's. Mustafar
  sits on top, so its copies win.
- **No `datatables/environment/mustafar.iff`** (optional). **No `ui_map_mustafar.dds`**: `swg tre planet register`
  draws one.

## Install (owner/coordinator)

1. **Client**: put `mustafar.tre` in the client folder **above** `kashyyyk.tre` (top mod).
   - Its CRC table and shared strings include Kashyyyk's and every mod below.
   - Then run `swg tre audit`.
2. **Server**:
   - Add `mustafar.tre` first in `TreFiles`.
   - Install the mod's server templates (`custom_scripts/object/mustafar/` and its include).
   - Add `"mustafar"` to `ZonesEnabled` and `ExtraPlanets`.
3. **Client registration**: `swg tre planet register`, together with Kashyyyk and Zeltros.

## Sources and credit

- Terrain and dungeon buildings: MTG (library).
- Client art: the "Mustafar for pre-CU (WIP)" community pack.
- Object placement: SOE's buildout tables (SWG Source).
- Region circles and the Mensix travel point: Stardust 3 (AGPL-3.0 Core3 fork) and SWG Ghosts
  (`custom_planet_travel_services.lua`). Only the data and the pattern were taken.

## Remaining work (plan)

1. **Creatures.**
   - Client templates in MTG: `object/mobile/som/shared_lava_flea`, `jundak`, `xandank`, `blistmok`, `tulrus`,
     `kubaza_beetle`, `sher_kar`, `mustafarian`.
   - Server mobiles: Stardust's `mobile/custom_content/som` (232 files) or Ghosts' `mobile/custom_content/som`.
   - Lairs and spawn groups: Stardust's 34 DSRC wildlife regions (`mustafar_native_*`).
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
