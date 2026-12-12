# NGE multi-crew (POB) ships: study and plan

Claude, 2026-12-12. Owner asked for the multi-crew ships ("work on the multi crew ones", plus the V-wing deed).
JTL is Codex's lane in `HANDOFF-CODEX.md`; this piece is claimed by Claude in GOALS.md (goal 7, nge_ships).

## What we found

- **Core3's ship-with-interior code works today and is not tied to ship names.** The stock YT-1300 launches from
  its deed, the player arrives in space already seated at its pilot station (`jtl/probe-yt1300`, 2026-12-12 10:17;
  the test client only saw fighters as "piloting", fixed in `core3client`, see below). Interior objects come from
  each ship's `childObjects` list (stations, terminal, escape hatch, interior components with their component slot).
  The "empty shell" classes in `JTL-GAPS.md` (capital ship, multi-passenger) are not used by these ships.
- **Limit: two gunner seats.** `ship_turret_menu_component.lua` only offers an upper and a lower turret
  (`ship_gunner0_pob`, `ship_gunner1_pob`). The pre-CU client already has slots `ship_gunner0..7_pob`. Ships with
  3-6 turret rooms (gunships, Black Sun transport) need the turret menu extended (Lua first; C++ only if the
  weapon-index mapping needs it).
- **Client side:** all the interiors are `PRTO 0004`, the same version as the stock YT-1300 interior, so the pre-CU
  client should load them. The mod TRE has to carry the layouts, room meshes and floors (yt2400: 189 files, 1
  missing optional `.cdf`).
- **Data side:** NGE has per-ship chassis tables for player_yt2400, the three gunships, the Y-8 and the Star
  Destroyer, but **no rows in `ship_turret.iff`** for any of them, and nothing for a player Lambda (it reuses the
  Imperial gunboat interior). No reference server (Ghosts, MTG, Stardust digest) has filled-in server templates;
  theirs are empty bodies.
- **Interior placements are the hand work.** NGE's server templates with station positions were never in client data.
  Plan: place each station at a real floor point of the right room (bridge, turretN, engineering), read from the
  room's `.flr` floor file, then check in game.
- The stock pre-CU player corvette's interior file is not on our client, so that ship was never usable here.

## The ships, in order

| Ship | Interior | Turret rooms | Notes |
|---|---|---|---|
| **YT-2400 (pilot)** | `yt2400.pob`, 7 rooms | none (turret from cockpit?) | closest to the YT-1300 recipe |
| Y-8 mining ship | `y8.pob`, 14 rooms | upper/lower (`turretcontrol_y8_*`) | own pilot chair and operations station objects |
| Rebel gunship | `rebel_gunboat_player.pob`, 15 rooms | 5 | needs the turret menu past 2 seats |
| Imperial gunship | `imperial_gunboat_player.pob`, 12 rooms | 6 | same |
| Black Sun (neutral) gunship | `blacksun_transport_player.pob`, 20 rooms | 6 | same |
| Lambda shuttle | Imperial gunboat interior | | no NGE chassis table for the player version |
| Corellian corvette, Star Destroyer (2005 E3) | huge | many | last, maybe never: size and turret count |

## Steps

1. `core3client`: find the ship above the pilot station (done in source 2026-12-12, compiles; needs the owner's OK
   to build on live). Then `jtl/probe-yt1300` should pass as a baseline.
2. Mod `nge_ships_pob` (new TRE, top of the chain): YT-2400 objects, interior, chassis and turret rows; server
   template with `childObjects`; deed on the starship vendor; plus the **V-wing reward chassis deed**
   (`object/tangible/ship/crafted/chassis/vwing_reward_deed.iff`, not on our client yet) on the vendor too.
   Test: deed, launch, seated at the pilot station, fly, land; walk to each station.
3. Owner looks at the YT-2400 in game (rooms line up, stations reachable).
4. Y-8, then the turret menu for 3+ gunners and the three gunships, then the Lambda.

## Status 2026-12-12 afternoon

All eight built into `DevKit/mods/nge_ships_pob` (see its README for the table, the gunner-seat change and the
install steps). The limit of two gunner seats is lifted in the checkout (C++ `SceneObjectImplementation`,
`LuaShipObject`; Lua `solo_turret_seat_menu_component.lua`); compiled in the scratch tree, not built on live.
Not installed; nothing tested on the server or seen in game.
