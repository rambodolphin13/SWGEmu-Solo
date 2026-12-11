# Space zones for the new planets

Status 2026-12-11 (goal 7): **space_kashyyyk works in a sandbox (server side), not installed, switched off.**
Nobody has seen it in the real game client yet. Mustafar, Zeltros, Hoth, Chandrila and Nal Hutta have no space
zone and none can be taken from SOE data.

## Which space zones exist

| Zone | Where the files are | Notes |
|---|---|---|
| `space_kashyyyk` | MTG (`mtg_patch_013_configurable_02.tre`) and SWG Source | Terrain (`STAT 0000`, same form as stock `space_naboo.trn`), skybox, planet sphere, asteroid particle. SWG Source also has its station, nebula, asteroid-field and loading-screen tables. |
| `space_ord_mantell`, `space_nova_orion`, `space_npe_falcon` | SWG Source only | NGE zones for content we do not have (Ord Mantell, NPE). Not looked at further. |
| `space_mustafar`, `space_zeltros`, `space_hoth`, `space_chandrila`, `space_hutta` | nowhere | NGE never had them. Mustafar was reached by ground travel. A new one would need a hand-made terrain file (a copy of a stock one with another skybox and planet), its own hyperspace points and spawns. |

`DevKit/mods/space_kashyyyk` is the only one built.

## What the pre-CU client needs to load a new space zone

This was read from the ninja-client source (`ClientBuild/swg-ninja-client/src`), which rebuilds our pre-CU client.

- **Scene loading is generic.** Any scene id that starts with `space_` is a space scene (`Game::sceneIdIsSpace`).
  The client opens `terrain/<scene>.trn` and reads it with `SpaceTerrainAppearanceTemplate`. There is no list of
  allowed space zones.
- **Terrain file**: `terrain/space_kashyyyk.trn` is `FORM STAT 0000`, the form the stock space zones use. It
  names:
  - the skybox mask `nebula_kash`. The client loads the 6 faces as `texture/nebula_kash_<front|right|back|left|top|bottom>.dds`.
  - `appearance/planet_kashyyyk.pln` (PLNT 0000, as stock), its 2 shaders and 4 textures.
  - `appearance/pt_kashyyyk_exploding_asteroid.prt` (PEFT 0002, as stock) and its 3 shaders and 3 textures.
  - Stock files the client already has: starfields, star shaders, `texture/env_space_corl.dds`, `stars_tato.tga`,
    the moon `planet_tatooine_moon_02.pln`.
- **Optional per-zone tables.** The client loads these when they exist and skips them when they do not:
  - `datatables/space/nebula/<scene>.iff`
  - `datatables/space/asteroidfield/<scene>.iff`
  - `datatables/space/spacestation/<scene>.iff` (zone map station markers)

  The SWG Source copies are NGE tables. They are **not** in the mod, because their column layout has not been
  checked against the pre-CU readers. Without them, space_kashyyyk has no nebula clouds and no asteroid fields.
- **Hyperspace points.**
  - Client and server both read `datatables/space/hyperspace/hyperspace_locations.iff`.
  - The mod carries the stock table (32 rows, the same on our client and server) plus 4 rows:
    - `space_kashyyyk_0` (-4400, 300, -4300)
    - `space_kashyyyk_1` (4700, 1800, -5600)
    - `space_kashyyyk_2` (5300, -2600, 4700)
    - `space_kashyyyk_3` (-1500, 3000, 6200)
  - The point names are in `string/en/hyperspace_points_n.stf`: the stock 102 entries plus 4.
- **Hyperspace map: limit.** `SwgCuiHyperspaceMap` has a fixed list of system buttons (Corellia, Dantooine,
  Dathomir, Endor, Lok, Naboo, Rori, Talus, Tatooine, Yavin 4) in the exe. There is no Kashyyyk button, so the
  hyperspace map window cannot offer space_kashyyyk.
  - Getting there works another way: type `/hyperspace space_kashyyyk_0` (the server checks the table), or launch
    from Kashyyyk.
  - A map button would need a client exe change and a UI page edit. Not done.
- **Planet name.** The zone map and waypoint text use `string/en/planet_n.stf` key `space_kashyyyk`. Stock does not
  have it. `planet_n.stf` belongs to `planets_registry.tre`, so this mod does not override it.
  - Until the registry adds `space_kashyyyk = "Kashyyyk System"`, the client shows the raw key there. That is
    cosmetic.

**Verdict:** the client can load space_kashyyyk. Nothing in the loader is tied to the stock zone list, and every
file is in a form the client reads. The real-client check is still the owner's.

## What Core3 needs

- `Core3.SpaceZonesEnabled` gets `"space_kashyyyk"`. `ZoneServerImplementation` builds one `SpaceZone` for each
  name; nothing else is hard-coded.
- `bin/scripts/managers/space/regions/space_kashyyyk_regions.lua`, which `SpaceManager::loadRegions` runs. Added
  empty: there are no spawn areas yet, because the NGE Kashyyyk ships have no pre-CU ship templates.
- `datatables/space/hyperspace/hyperspace_locations.iff` with the new rows. The server's `ShipManager` reads it from
  the TREs at boot, so `space_kashyyyk.tre` has to be in the server `TreFiles`.
- Launching from Kashyyyk: `jtlLaunchPoint = {"space_kashyyyk", -4400, 300, -4300}` in
  `managers/planet/extra/kashyyyk_main.lua`.
  - While the space zone is off, `ShipControlDevice::launchShip` finds no zone and the launch does nothing, as
    before. No crash.
- Not done:
  - space stations (no pre-CU `spacestation_kashyyyk` template)
  - ship spawns, missions, and landing from space (pre-CU lands through station / planet comm menus that list
    stock planets)

## Files

- **Client and server TRE**: `DevKit/mods/space_kashyyyk/space_kashyyyk.tre` (23 files, md5
  `2ac1e0e0455f3ec17ba977fbd05603fa`). Built from `DevKit/mods/space_kashyyyk/files`, which was taken from the
  library: MTG for the terrain, its textures and the planet; the stock client tables with rows added.
  `DevKit/mods/*/files` and the TREs are git-ignored, so the mod exists only on disk.
  - No file overlaps another mod TRE.
  - `hyperspace_locations.iff` and `hyperspace_points_n.stf` are whole stock files. If another mod ever changes
    them, merge the two.
- **Server Lua** (this checkout):
  - `bin/scripts/managers/space/regions/space_kashyyyk_regions.lua`
  - the `jtlLaunchPoint` line in `managers/planet/extra/kashyyyk_main.lua`
- **Test**: `DevKit/scenarios/planets/space-kashyyyk.json`. It launches from Tatooine, hyperspaces to
  space_kashyyyk_0, flies there, and hyperspaces back to Tatooine. The headless test client does not draw, so this
  proves the server side and the table only.

## Sandbox result

2026-12-11, sandbox nge-planets: **`DevKit/scenarios/planets/space-kashyyyk.json` 7/7 pass.**

- Setup: the journal + floor-range core3 build, `space_kashyyyk.tre` first in `TreFiles`, and `space_kashyyyk` in
  `SpaceZonesEnabled`.
- What passed: launch from Tatooine, `/hyperspace space_kashyyyk_0` arrives in space_kashyyyk, flying there has
  no resyncs, then hyperspace back to Tatooine.
- core3.log: "Space Zone: space_kashyyyk deployed", 0 regions. Two warnings, both harmless:
  - "Nebula table for space_kashyyyk could not be found". The server also reads the optional nebula table.
  - "Space configuration settings not found". `space_manager.lua` has no `space_kashyyyk` table, because there
    are no stations.

  No errors.
- Not tested:
  - launch from Kachirho (it needs a ship terminal run on Kashyyyk)
  - anything the real client draws

## Install (owner/coordinator, not part of the planet bundle unless the owner wants space)

1. Add `space_kashyyyk.tre` to the client cfg (`searchTree_00_<top priority>`) and to the server `TreFiles` (first in
   the list).
2. Add `"space_kashyyyk"` to `SpaceZonesEnabled` in `config-local.lua`.
3. Restart. Check in the real client:
   - `/hyperspace space_kashyyyk_0` shows the Kashyyyk skybox and planet
   - launching from Kachirho lands in space_kashyyyk
4. Planets registry: add `planet_n` `space_kashyyyk`.
