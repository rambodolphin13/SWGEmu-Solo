# Pilot special abilities

2026-12-12 · original audit `52dabf9777` · local server `3171ca03d9` · DevKit `043b571`

All 22 pilot commands have local ship handlers. The skill table grants 23 abilities because
Rebel and Neutral both learn `iffscramble`. The tuning below is provisional. No live release is implied.

## Flight rules

The pilot must be at the controls of a fighter in space, outside hyperspace and docking.
Cooldowns begin on success and are shared across ranks in each family.

| Commands | Current behavior |
|---|---|
| `ethrust`, `eshields`, `eweapons` | For 15 seconds the selected system runs at 160% and the other two at 55%. Engine efficiency, effective shield protection and weapon damage use separate multipliers. One emergency mode per 60 seconds. |
| `iffscramble` | Blocks AI target validation and new AI shots for 15 seconds. It does not erase projectiles in flight or prevent player targeting. 60-second cooldown. |
| `vrepair`, `vrepairother` | Move health from above-average components to the worst installed component by fraction remaining, without creating health or disabling donors. Self or friendly pilot within 500 m. 10-second cooldown. |
| `jstart1` through `jstart3` | Spend half a capacitor to refill a nearby friendly pilot's missing shields proportionally. Higher ranks can contribute up to 50% or 90% of each donor shield bank's capacity if needed. 500 m range and 10-second cooldown. |
| `epulse1` through `epulse3` | Spend 25%, 50% or 75% capacitor within 300, 400 or 500 m. Rank 2 damages one subsystem. Rank 3 drains half the user's shields and damages all working subsystems on attackable ships. |
| `nblast` | Requires a nebula. Explodes within 600 m. Like pulses, this respects attackability, leaves at least one point on damaged chassis and components, and shares a 15-second cooldown. |
| `bstrike1` through `bstrike3` | Call 2, 4 or 6 TIE bombers against an attackable NPC within 1500 m. They leave when the target disappears. |
| `ptrap1`, `ptrap2` | Draw 3 or 4 autonomous Black Sun fighters. They can attack the caller. Each call family has its own 60-second cooldown and a 60-second lifetime. Temporary ships grant no loot, XP or journal credit. |
| `inspacerepair`, `inspacereload`, `inspacerr` | While stopped and safe, summon a service ship. Confirm the 30-second quote to pay cash. One credit per repair point rounded up in total, five per round. Repair and magazine fill stop at 80% capacity, rounded down to whole rounds with a minimum of one. Ammo quality is unchanged. |

## Sandbox verification of the 21 additions

Testcodex on `codex-power`, December 12, 2026, backup `20261212-155745-before-nge-tcg-mounts2`.
The private binary used the checkout's 30 gameplay files and a test-only probe.
The probe grants cross-faction abilities directly. No trainer or graphical client is exercised here.

| Flight (Eastern) | Required checks | Observed results |
|---|---|---|
| `jtl/special-systems` 16:45:29 | 43/43 | All three power splits, IFF state and expiry, cooldown and target checks. Component health stayed at 1,479 rounded points. Cancellation preserved the damage. Repair, reload and combined service debited 100, 40 and 140 cash. |
| `jtl/special-support` 16:47:56 | 20/20 | Testpcodex flew the receiving Z-95. At 800 m Jump Start failed. At 150 m all ranks restored shields. Rank 1 took the source capacitor from 500 to 250. Ranks 2 and 3 also spent shield energy. Remote repair raised engine health from 20 to 315. |
| `jtl/special-combat` 16:52:49 | 34/34 | All three pulses hit ships. Bomber groups of 2, 4 and 6 had defenders and left on target destruction. Pirate groups of 3 and 4 blocked service. Nebula Blast registered hits inside a Tatooine nebula. |

The fixture staged the receiver's position and resources. The service test used a simulated
10-round magazine. The tests do not measure actual missile performance, incoming damage
during each power mode, PvP balance, or end-to-end pilot progression. GM commands supply
combat targets and remove them to check departure. The probe observes AI assignments and
nearby ships. It does not establish bomber accuracy or verify every reward path.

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
2. All rows allow a fighter pilot and block the pilot of a walkable ship (`PILOTINGPOBSHIP`). See `objects/ship/events/InsertPilotIntoShipTask.h:66–84`, `CommandConfigManager.cpp:247–257` and `objects/creature/commands/QueueCommand.h:138–139`. All also allow the operations state. Only `iffscramble` and `pumpreactor` allow gunner and ship-interior states. These masks reject forbidden states without requiring a pilot seat. The shared handler also checks the pilot seat and ship.
3. `PilotSpecialCommand.h` handles 21 named commands. The four `objects/ship/Pilot*.h` files contain the temporary effects, resource transfers, NPC calls and service purchases.
4. **Separate working code** exists for shipboard droid programs. The registered command is `droid`. `managers/ship/ShipManager.cpp:403–434` loads 52 distinct programs from `bin/scripts/managers/space/droid_commands.lua`. `DroidCommand.h:50–214` checks the interface, installed program and cooldown, then modifies ship components, shields or capacitor state. The old survey's count of 53 and `/droidcommand` spelling do not match this registration. Seven additional test grants belong to `pilot_spacetest`.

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
        assert 'PilotSpecialCommand<PilotSpecial::Kind::' + name + '>' in text and 'doCombatAction' not in text
```
