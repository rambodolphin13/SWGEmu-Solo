# Atmospheric flight (goal 1)

Fly your own starfighter over a planet, then land wherever you are. Switch: `Core3.JTL.AtmosphericFlight`
(`bin/conf/config.lua`, JTL table; off when missing).

## How players use it

- Outdoors, on foot, on any ground planet: open the datapad, radial on the ship, **Fly From Here**. The ship comes
  down 30 m above you and you take the pilot seat (scene reload, like a launch into space).
- While flying: radial on the ship in the datapad, **Land Here**. You are set down on the ground under the ship and the
  ship goes back into its device.
- Same rules as a starport launch: you must own the ship, be certified to fly it and have an engine installed. Not in
  combat, not mounted, not inside a building.
- Non-POB ships only. POB (ship-interior) ships stay space-only; their interiors are what crashed other servers in
  ground zones.
- Logout, disconnect or server restart while flying puts you back on the ground at the take-off spot, with the ship
  stored. Companions that are out come aboard as in space (their gunner/wingman jobs only run in space) and come back
  out when you land.

## How it works (Core3)

Ships already go through the generic zone code: once a ship is in a ground zone, `SceneObject` sends it through
`GroundZoneComponent`, ship movement (`ShipUpdateTransformCallback`) does not care about the zone type, and the ship
forwards what it sees to the people aboard (`ShipObject::notifyInsert`). The changes:

| File | Change |
|---|---|
| `conf/ConfigManager.h` | `isAtmosphericFlightEnabled()` |
| `objects/intangible/ShipControlDevice{.idl,Implementation.cpp}` | radial 132 Fly From Here / 133 Land Here; `launchIntoAtmosphere`, `landFromAtmosphere` |
| `objects/intangible/tasks/LaunchShipTask.h` | atmospheric mode: fixed launch point in the ground zone; launch location = take-off spot |
| `objects/scene/components/GroundZoneComponent.cpp` | `switchZone` accepts a ship as the new parent (pilot slot), scene reset then objects, as in space |
| `objects/player/components/PlayerZoneComponent.cpp` | don't store the ship you are boarding; don't flag a teleport the client is never asked to acknowledge (that dropped every ship update as `ghost-TP`) |
| `objects/ship/events/InsertPilotIntoShipTask.h` | set PILOTINGSHIP again after the ground switch (it clears space states) |
| `objects/player/PlayerObjectImplementation.cpp` | logout in a ship over a planet saves the launch location, like space |
| `managers/companion/AccountCompanionManager.cpp` | companions board a ship over a planet instead of spawning beside the pilot in mid-air |

## Tests (DevKit)

- `jtl/atmo-fly-land`: Fly From Here near Mos Eisley, pilot seat, 400 m out and 200 m back with no server resync,
  Land Here, set down under the ship (not at the take-off spot), walk.
- `jtl/atmo-disconnect`, then (3+ min later) `jtl/atmo-after-disconnect`: drop the connection mid-flight; log back in
  on foot at the take-off spot, ship stored and usable.
- The `ship` and `fly` steps take `"atmo": true` to accept a ship over a ground zone.

Results 2026-12-07, sandbox `atmo` (restore of backup `20261207-191030-before-atmo`, build
`/opt/swgemu-build/atmo`): see GOALS.md goal 1.

## Limits and open questions

- **Steer with keys over a planet.** Owner tried it 2026-12-07: over a ground zone the pre-CU client does not hand the
  mouse to the ship (it still fires), so the ship flies level. Pitch and yaw bound to keys (Options > Keymap, ship
  controls) work. In space the mouse steers as usual.
- **No collision** with terrain, buildings or objects (owner, 2026-12-07): the client doesn't stop the ship over a
  planet, and the server doesn't check either.
- Other objects (NPCs, players) appear at the ground close-object range (about 192 m). At fighter speeds they pop in
  late. Raising the range for everyone crashes clients in busy cities; a ship-only range is the known next step.
- Ship packets carry positions up to +-8000 m, so the outer 192 m of a 16 km planet can't be flown.
- No combat in atmosphere: ground NPCs don't attack ships, and space NPC ships don't spawn on planets.
