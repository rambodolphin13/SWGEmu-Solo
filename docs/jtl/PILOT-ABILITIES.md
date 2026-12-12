# Pilot special abilities

2026-12-12 · original audit `52dabf9777` · local server `61225e77fa` · DevKit `7170f7f`

**Pump Reactor passed its sandbox flight checks.** The remaining 21 of 22 registered commands
still call the ground combat handler. There are 23 grants because Rebel and Neutral both learn
`iffscramble`.

## Pump Reactor

Imperial Procedures I grants `/pumpreactor`. The pilot must be at the controls of a fighter in
space with a functional engine and reactor, outside docking and hyperspace. The command takes
no target. The local command description specifies temporary reactor and engine output increases.
The 20% bonus, 15-second duration and 60-second pilot cooldown are provisional tuning choices.

The ship applies the multiplier to effective component output after accounting for damage and
droid tuning, within the usual efficiency cap. This affects reactor generation and engine performance.
The effect is a transient ship task. Expiry removes it and refreshes the engine values. Leaving
the zone cancels it, and a new launch clears it before the normal droid reset. No bonus is saved
to the equipment. The cooldown stays with the pilot.

Testcodex on `codex-power`, December 12, private Core3 build using backup
`20261212-155745-before-nge-tcg-mounts2`. The test fixture reports server values through system
messages. See `DevKit/tests/jtl_fixture/README.md` for the build and run procedure.

| Scenario | Start (Eastern) | Checks | Evidence |
|---|---|---|---|
| `jtl/pump-reactor` | 16:16:38 | 43/43 | No effect before training. Colzet taught Procedures I. Activation, stacking prevention, expiry, reuse and early landing passed. |
| `jtl/pump-disconnect` | 16:20:12 | 7/7 | A separate flight closed the client while both outputs were at 120%. |
| `jtl/pump-return` | 16:20:28 | 5/5 | A new client resumed the same ship. Output was 100% after the deadline and the cooldown still applied. |

The main run staged the prior Imperial skills and 7,500 XP. It earned the actual lesson through
the trainer. The fixture then set the same efficiency values that droid tuning uses. Reactor
output rose from 110% to 132%, engine output from 125% to 150% and maximum speed from 69.82
to 83.79. All three returned to their tuned values after 15 seconds. Relaunching returned both
outputs to the normal 100% launch baseline. The disconnect pair staged the ability directly.
These GM flights did not verify a graphical cockpit, droid program installation or player balance.

## What a pilot can learn

| Box | Rebel Navy | Imperial Navy | Neutral |
|---|---|---|---|
| Procedures 1 | `iffscramble`, `jstart1` | `pumpreactor` | `ethrust` |
| Procedures 2 | `eshields`, `vrepair` | `eweapons` | `ptrap1` |
| Procedures 3 | `jstart2`, `inspacerepair` | `bstrike1`, `nblast` | `iffscramble`, `epulse1` |
| Procedures 4 | `inspacereload`, `vrepairother` | `bstrike2` | `epulse2` |
| Master | `jstart3`, `inspacerr` | `bstrike3` | `ptrap2`, `epulse3` |

The local client and server agree on the skill and command tables. Each of these 15 boxes grants 20 points of `pilot_special_tactics`. I found no consumer of that modifier in the server source or Lua. Master boxes also grant certifications. The table covers only the specials.

**Trainer access has changed since the original gap survey.** Imperial trainers now exist. All 12 Procedures skills have explicit grants in `bin/scripts/screenplays/space/conversations/`. Vortex and Crimson Phoenix both grant Rebel Procedures 4. The [local Havoc change](SQUADRON-PORT-PLAN.md#12-patrol-timers-and-pilot-progression) adds all four of Arkon's lessons. The sandbox test earned each skill through his dialogue after staging XP and combat outcomes. The three master awards are selected in `space/squadrons/KesselMasterEncounterScreenplay.lua:475–491`. These are code paths. See the [squadron flight log](SQUADRON-PORT-PLAN.md) for tested missions.

## Command registration and remaining gaps

Paths below are relative to `MMOCoreORB/src/server/zone/`.

1. `managers/skill/SkillManager.cpp:69–105,386` loads the skill commands and adds the abilities. `managers/objectcontroller/command/CommandConfigManager.h:135–141` loads the space table. All 22 rows are enabled and require the same-named ability. `CommandConfigManager4.cpp:294–328` registers their handlers. `ObjectControllerImplementation.cpp:87–100` enforces the ability.
2. All rows allow a fighter pilot and block the pilot of a walkable ship (`PILOTINGPOBSHIP`). See `objects/ship/events/InsertPilotIntoShipTask.h:66–84`, `CommandConfigManager.cpp:247–257` and `objects/creature/commands/QueueCommand.h:138–139`. All also allow the operations state. Only `iffscramble` and `pumpreactor` allow gunner and ship-interior states. These masks reject forbidden states without requiring a pilot seat. New effects need an explicit role and ship check.
3. Except for Pump Reactor, every handler checks state and locomotion, then calls `doCombatAction(creature, target)`. `objects/creature/commands/CombatQueueCommand.h:149–244` rejects absent and self targets, uses the character's equipped item and calls the ground combat manager. Even a self buff lacks a valid no-target path. The table's script hook names have no matching implementations in the checkout.
4. **Separate working code** exists for shipboard droid programs. The registered command is `droid`. `managers/ship/ShipManager.cpp:403–434` loads 52 distinct programs from `bin/scripts/managers/space/droid_commands.lua`. `DroidCommand.h:50–214` checks the interface, installed program and cooldown, then modifies ship components, shields or capacitor state. The old survey's count of 53 and `/droidcommand` spelling do not match this registration. Seven additional test grants belong to `pilot_spacetest`.

## Suggested implementation and acceptance order

Use the local `string/en/cmd_d.stf` descriptions for effect intent. Strength, duration, costs and cooldowns still need tuning. Test in a sandbox with an earned box and a negative control lacking the ability. Require both a visible result and a matching scenario `expect` for the effect. Capture before/after ship values if the tester cannot yet observe them.

| Order | Ability family | What the pilot should see and the scenario should verify |
|---|---|---|
| 1 | `pumpreactor`, `ethrust`, `eshields`, `eweapons` | Pump Reactor passed the checks above. Verify the other three emergency power tradeoffs independently. |
| 2 | `vrepair`, `vrepairother`, `jstart1–3` | Emergency repair redistributes component damage. Jump Start spends pilot energy to restore a nearby friendly ship's shields. Check both ships, missing resources, range and hostile-target rejection. The documented Jump Start 1 threshold is 50% capacitor charge. |
| 3 | `iffscramble`, `epulse1–3`, `nblast` | Observe targeting disruption and recovery, pulse cost and nearby shield or subsystem changes, and Nebula Blast rejection outside a nebula. Test both trees sharing IFF. |
| 4 | `bstrike1–3`, `ptrap1–2`, `inspacerepair`, `inspacereload`, `inspacerr` | Verify bomber targeting, pirate arrivals and cleanup on abort. For service ships check stopped and safe conditions, quote, cancellation, one charge, actual repairs or replenishment, and departure. |

## Repeat the offline check

From the workspace's `DevKit` directory run this Python with `python -B`. It uses the kit's in-memory index and reads local files only. A changed handler should fail the final assertion and prompt a fresh review.

```python
import re
from pathlib import Path
from swgkit import config
from swgkit.formats import parse_datatable
from swgkit.mounts import MountView, TreIndex, client_mounts, server_mounts

idx = TreIndex(':memory:')
client = MountView(client_mounts(config.path('client_dir'), config.load()['client_cfg']), idx)
server = MountView(server_mounts(config.path('server_bin'), config.path('tre_dir')), idx)
def rows(name):
    path = 'datatables/' + name + '.iff'
    data = server.read(path)
    assert data == client.read(path)
    cols, _, records = parse_datatable(data)
    return [dict(zip(cols, r)) for r in records]

boxes = [r for r in rows('skill/skills')
         if re.fullmatch(r'pilot_(rebel_navy|imperial_navy|neutral)_(procedures_0[1-4]|master)', r['NAME'])]
grants = [s for r in boxes for s in r['COMMANDS'].split(',')
          if s and not s.startswith(('cert_', 'private_'))]
commands = {r['commandName']: r for r in rows('command/command_table_space')}
src = Path('../SWGEmu-Solo/MMOCoreORB/src/server/zone')
factory = (src / 'managers/objectcontroller/command/CommandConfigManager4.cpp').read_text()
assert (len(boxes), len(grants), len(set(grants))) == (15, 23, 22)
for name in sorted(set(grants)):
    row = commands[name]
    assert not row['disabled'] and row['characterAbility'] == name
    cls = re.search(r'registerCommand<(\w+)>\(String\("' + name + '"', factory)[1]
    text = (src / 'objects/creature/commands' / (cls + '.h')).read_text()
    print(name, cls, row['S:pilotingShip'], row['S:pilotingPobShip'])
    if name == 'pumpreactor':
        assert 'ReactorPump::DurationMs' in text and 'doCombatAction' not in text
    else:
        assert 'return doCombatAction(creature, target);' in text
```
