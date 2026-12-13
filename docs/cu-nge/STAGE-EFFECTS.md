# Stage effects: design (suggested)

Claude, 2026-12-12. Owner: "Yes, write it". Status: owner approved the defaults ("yes build it with those defaults"). **Built and sandbox-tested 12-12 21:04, not
installed**: `DevKit/mods/nge_stage/README.md`. Differences from this design: no outdoor mode, and picking up the
generator leaves its hologram until "Backdrop off", "Stop all" or a restart. NGE's own scripts for these items aren't
in the TREs or the Reference Library (MTG has only an empty draft schematic and collection templates), so the behavior
is ours.
Background: `MISSING-CONTENT.md`, "Review 2026-12-12 18:30" (entertainer consoles).

## What NGE had

Five items in `object/tangible/item/entertainer_console/`. Their client templates and art are in the SWG Source library.
NGE's own descriptions say what they do; no NGE script for them survives, so the behavior below is ours.

| Item | NGE model | NGE description |
|---|---|---|
| Stage Controller | professor's desk | "allows the user to control various stage props and machinery in the same room" |
| Fog Machine | substance analyzer | "designed to create a persistant fog cloud" |
| Stage Smoke Machine | electronic power unit | "generate smoke effects for a stage performance ... activated through a stage controller" |
| Stage Pyrotechnic Machine | substance analyzer | "generate pyrotechnic effects ... activated through a stage controller" |
| Backdrop Generator | (generic) | "generate backdrop holograms ... activated through a stage controller" |

The 20 "Holographic Backdrop" pieces now on the decor vendor are internally `stage_generated_backdrop_*`: they are
what the generator projected.

## The effects: the pre-CU client already has them

No new art is needed. Every effect below is in the client we play, checked with `swg tre find --view client`:

| Machine | Effect files (client) | Kind |
|---|---|---|
| Fog | `droid_effect_fog_machine.cef`, `droid_effect_dry_ice.cef` | lingering cloud; repeated to keep it up |
| Smoke | `entertainer_smoke_bomb_level_1/2/3.cef` | burst, three sizes |
| Pyro | `entertainer_fire_jets_level_1/2/3.cef` | fire jets, three sizes |
| Pyro finale | NGE `stage_controller_explosion_1.cef` (its particle `pt_sm_explosion.prt` and sound are in the client; only the 120-byte .cef ships in the mod) | one explosion |
| Lights (optional, see questions) | `entertainer_color_lights_level_1/2/3.cef`, `entertainer_spot_light_level_1/2/3.cef` | |

NGE's own fog (`halloween_fog_machine.cef`) needs a particle the client lacks, so we use the droid fog instead.

## How it works (suggested)

Place the controller and any number of machines as furniture in the **same room (cell)** of a structure. Use the
controller's radial menu:

- **Fog**: on / off. Fog plays at every fog machine in the room and repeats every few seconds until turned off, or
  for at most 10 minutes.
- **Smoke**: small / medium / large burst at every smoke machine.
- **Pyro**: small / medium / large fire jets at every pyro machine.
  - **Finale**: one explosion at each pyro machine.
- **Backdrop**: next / previous / off. The generator shows one of the 20 backdrop holograms at its own spot and
  facing. "Next" swaps it for the following one. The hologram is temporary: it is not saved, can't be picked up, and
  goes away on "off", on a server restart, or when the generator is picked up.
- **All off**: stops the fog and removes the backdrop.

Who can use it: the structure's owner and anyone on its admin list. Machines in other rooms or other buildings
don't react. Outdoors (no room), the controller works the machines within 15 m.

Limits, to keep the server and the client calm: at most 8 machines answer one controller; a burst can't be repeated
for 3 seconds.

### Compared with the stock entertainer effects

Pre-CU entertainers already have `/firejet`, `/smokebomb`, `/colorlights` and similar. Those cost Action, need the
right performance skill, require you to be performing, and play on the entertainer. The stage set plays on fixed
props around the stage, costs nothing and needs no skill. So it complements the skills rather than replacing them,
for example a band's show in a player cantina or a house party.

## Build (when approved)

The house sign and capacity items' pattern: header-only C++, so only a normal core3 rebuild, no database change.

- `SoloStageControllerMenuComponent.h`: radial menu and permissions. It finds the machines in the controller's cell
  by template name and plays the effects with `SceneObject::playEffect`, the same call the droid effect modules use.
- `SoloStageFogTask`: repeats the fog. Running fog is remembered in memory only; a restart simply stops it.
- Backdrop: the generator creates the hologram as a temporary object in its cell, so nothing is written to the
  database.
- **Mod `nge_stage`**: the 5 client templates, plus the one .cef. Server templates point the controller at the
  component. A row for each on the decor vendor.
- **Tests**, in a sandbox first. In a placed house: place a controller and one of each machine, then use each
  radial entry and expect its system message. Also check the refusals: someone not on the admin list, and a
  controller with no machines in the room.
- **Not testable by us**: how the effects look on the props, which only you can check in game.

Estimate: one session to build, test in a sandbox, then install with your OK.

## Questions for the owner

1. **Cosmetic only, or a small gameplay bonus?** For example, a performance in a room with a running stage set gives
   the entertainer a bit more XP, or makes the audience buffs a little stronger. Claude's default: cosmetic only.
2. **Prices on the decor vendor?** Claude's default: controller 25,000; each machine and the generator 10,000.
3. **Light machines?** NGE had no light machine, but the client has colored-light and spotlight effects. A
   "Lights" entry could play them at the controller. Claude's default: leave them out, to stay with NGE's set.
4. **Who may use the controller?** Claude's default: owner and admins only; a "let performers use it" switch could
   come later.
