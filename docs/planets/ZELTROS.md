# Zeltros

Status 2026-12-10: **works in a sandbox, not installed.** The server side is in this checkout but switched off. The
client TRE is built and audited (`DevKit/mods/zeltros/zeltros.tre`). Nobody has looked at it in the real game
client yet. The recipe this followed is [ADDING-A-PLANET.md](ADDING-A-PLANET.md).

Zeltros is a community planet pack (Naboo-style cities, 16 km terrain). Its files came in as the DevKit mod
`zeltros` (`DevKit/mods/zeltros`: `files/` = client, `server/` = object templates, `pack_server/` = the pack's
original Lua).

## What is in the game

- Terrain, sky and regions: Zeltros City, Paradise, Cinco Lake and Imir Zel are named cities; there are no-build
  strips along the edges and no-spawn areas around the POIs.
- 3,588 snapshot objects: the cities with their cantina, hotel, guild halls, bazaar, bank and mission terminals.
- Five travel points. Each port building brings its own shuttle, ticket collector and travel terminal:

| Point | Kind | Routes |
|---|---|---|
| Zeltros City Starport (167, -3579) | starport, interplanetary | Corellia, Naboo, Tatooine, 1,500 cr |
| Imir Zel (4840, 3580) | outpost starport, interplanetary | same |
| Zeltros City Shuttleport (-874, -3254) | shuttleport | on Zeltros |
| Paradise Beach (-3341, -2115) | shuttleport | on Zeltros |
| Cinco Lake (4159, -1843) | shuttleport | on Zeltros |

- Two character builder terminals (Zeltros City, Imir Zel), as on the stock planets.
- Ticket terminal: a Zeltros button on the galaxy map (right of centre, at 405,215), Naboo's planet model, and a
  map drawn from the terrain. The datapad planet map shows the same picture and seven Zeltros map points.
- Weather like Naboo. GCW is on. Player cities: none allowed (`CitiesAllowed` row is all zeros).

## Tests

Sandbox `zeltros` (restored from backup `20261210-210002-auto`, slot 3), tester `claude`:

- `planets/zeltros-arrive`: **19 passed, 0 failed.** GM warp to every travel point; each has its shuttle,
  collector and terminal (starport terminals inside); both character builders.
- `planets/zeltros-travel`: **13 passed, 0 failed.** Bought a ticket at Keren Starport and rode the shuttle to
  Zeltros City Starport. Rode Zeltros City Shuttleport to Paradise Beach. Bought tickets home from both Zeltros
  starports. A Zeltros to Lok ticket is refused (no fare).
- `core3.log`: the zone loads (terrain, 15 regions, 3,588 snapshot objects, fares, weather, GCW). It logs no
  warning or error that the live log does not already have.

## What was changed in the pack

`swg tre planet snapshot zeltros --write` fixed 72 snapshot templates that the game lacks (the pack was made for a
server with Kashyyyk, Mustafar and CU-era content). Full list: `DevKit/mods/zeltros/snapshot-zeltros.json`.
Original: `DevKit/mods/zeltros/orig/snapshot/zeltros.ws`.

- 8 buildings swapped for a stock building with the same interior: quest houses (Syren safehouse, trapped family,
  Trandoshan slave house, Tosche Station, Darklighter estate, Cale Herron) became the matching player-house
  styles.
- 3 furniture names fixed (`frn_all_*` without `shared_`).
- 60 templates dropped (221 objects plus 34 inside them): 23 Kashyyyk props and houses, 2 Mustafar temple pieces,
  destroyed Naboo buildings, Hoth and Halloween items, collection items (Dwartii statues), the barn and diner,
  `shared_sm_hut`, `city_flower_03` (26 of them), an NPE Z-95.

When the Kashyyyk mod is installed, run `swg tre planet snapshot zeltros --write` again: it plans from the
original, so the Kashyyyk objects come back.

Other pack fixes: the region `westegde_zeltros_nobuild` is now `westedge_zeltros_nobuild`. Starport landing range
is 6, as on the stock starports.

## Not done / known gaps

- **No creatures or NPCs.** The pack's spawn areas are commented out and it has no spawn groups or city
  screenplays. Zeltros is empty apart from terminals.
- **No resources**: `activeZones` (`resource_manager.lua`) does not list it. The resource tree has no Zeltros
  natives yet.
- Missions, bounty targets, fishing colour, GCW crackdown, Frontier bazaar list, JTL launch point: not set.
  Mission terminals exist, but nobody has checked what they offer.
- Loading screen: the generic tips (`datatables/loading/zeltros.iff` is a copy of `general.iff`).
- Never seen in the real client: the galaxy-map button, the map picture, the city buildings and the terrain.
  The kit only checked that the files are valid and complete.

## Install (owner)

All in one go, after a backup. Client and server need the same TRE.

1. **Client** (both client folders): copy `DevKit/mods/zeltros/zeltros.tre`
   (md5 `26c839fd5d06910132d1be4e02c5404d`) in. Set `searchTree_00_37=zeltros.tre` and `maxSearchPriority=37`.
   It goes above `nge_tcg.tre`: its CRC table and `frn_n/d.stf` already carry `nge_tcg`'s rows.
2. **Server TREs**: copy it to `/home/swgemu/tre` and to SWGSPProject `tre`.
3. **Server config** (`bin/conf/config.lua`): remove the `--` from `--"zeltros.tre"` (first in `TreFiles`) and
   from `--"zeltros"` in `ZonesEnabled`.
4. **Object templates**: `swg tre install-mod zeltros --yes` (switches on the commented include in
   `custom_scripts/object/serverobjects.lua`), or remove that `--` by hand.
5. Sync scripts and conf, restart. In `core3.log` look for `[PlanetManager zeltros] INFO - Loaded 3588 client
   objects from world snapshot.` Then run `swg tre audit` and
   `swg test run planets/zeltros-arrive planets/zeltros-travel`.
6. In game: open a starport's ticket terminal and check the Zeltros button and map. Ride there and look at Zeltros
   City.

Undo: put the three `--` back, sync, restart, then take `zeltros.tre` out of the client cfg. Players standing on
Zeltros when it is switched off need a GM teleport.

## Files

- Checkout: `bin/scripts/managers/planet/extra/zeltros.lua`, `planet/zeltros_regions.lua`, the `ExtraPlanets`
  list in `planet/planet_manager.lua`, `weather_manager.lua`, `city_manager.lua`, `conf/config.lua` (commented),
  `custom_scripts/object/zeltros/` + commented include.
- DevKit: `mods/zeltros/` (`zeltros.tre`, `planet.json`, `snapshot-zeltros.json`), `scenarios/planets/`,
  `swgkit/planets.py` (`swg tre planet ...`).
