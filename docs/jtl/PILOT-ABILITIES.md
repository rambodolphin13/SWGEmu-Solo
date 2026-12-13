# Pilot special abilities

2026-12-12 · original audit `52dabf9777` · pilot commands `3171ca03d9` · DevKit `043b571`

Magazine and service fixes `6476e3b486` with DevKit `53f6aca`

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

## IFF targeting and pursuit measurements

December 13, 2026, Eastern. Testcodex used the headless client on the private
`codex-jtl-five` restore. DevKit scenario `jtl/npc-scramble` stages Rebel novice,
Procedures I and one Hutt fighter. It removes both staged skills after landing.
The scenario requires incoming damage, no new shots during the observation window,
effect expiry and renewed fire from the same fighter. The audit rejects competing
shooters and checks damage on the same pilot ship. A projectile already in flight
can still land after activation.

| Run | Checks | Time between active samples | First new shot after command | Shield loss on first hit before and after |
|---|---:|---:|---:|---:|
| 03:37:25 | 20/20 | 11.954 s | 25.470 s | 11.2 percentage points each |
| 03:39:28 | 20/20 | 11.952 s | 23.244 s | 11.2 percentage points each |

The effect was off at the sample around 16 seconds. Both runs allowed a flyby
after expiry. The original stationary run at 03:34:34 passed suppression but
the fighter did not fire again within the observation period. Reacquisition time
depends on the encounter and should not be used as the effect duration.

Run `python -B scenarios/jtl/combat_evidence.py <run-directory>` from DevKit
to check a successful sandbox report against its raw event stream. For Tier 2
RSF, Smuggler and Havoc flights the audit verifies the assigned ships and
measures from approach completion to destruction. It excludes ships with earlier
damage packets or position corrections during approach. Of 20 targets in the
01:56:41, 02:36:00 and 02:56:18 runs, 10 met these criteria. Two RSF Enforcers
had a median pursuit of 180.7 seconds and two Havoc TIEs had a median of 56.1
seconds. These flights used a staged Z-95 and an invulnerable pilot. Fire counts
are client attempts, and damage packets do not identify the shooter. The sample
does not justify changing AI health or recharge rates.

## Ace certification checks

On December 13, 2026, ten connected headless runs on the disposable
`codex-jtl-five` server passed 706 checks. DevKit c442e7f stages the Kessel
battle outcomes. The pilot claims mastery through the trainer. A server probe
checks the master skill, seven hull permissions, both final ordnance grants
and the level 6 droid grant before the claim, after it and after surrender.
The sampled permissions cleared on surrender and all badges persisted.
These checks do not exercise actual hull launches, the title UI or Kessel combat.

| Squadron | Run (Eastern) | Passed | Badge | Observation |
|---|---|---:|---:|---|
| Vortex | 04:20:17 | 60 | 130 | Retained |
| Havoc | 04:33:40 | 159 | 131 | New |
| Crimson Phoenix | 04:26:59 | 64 | 132 | New |
| Inquisition | 04:25:17 | 62 | 133 | New |
| Black Epsilon | 04:23:36 | 62 | 134 | New |
| Storm | 04:16:38 | 62 | 135 | New |
| RSF | 04:28:43 | 59 | 136 | New |
| CorSec via Declann | 04:30:20 | 60 | 137 | Retained |
| CorSec via Burke | 04:32:02 | 57 | 137 | Retained |
| Smuggler | 04:21:57 | 61 | 138 | New |

The first Vortex run at 04:18:26 recorded the new 130 badge but failed two
assertions because an old XP comment had transposed Naboo and Corellia.
The corrected expectations follow the badge table. CorSec already had 137
before this series, so neither branch independently proves a first award.

## Squadron lesson verification

December 12, 2026, Testcodex on the isolated `codex-lessons` restore. The nine final runs
matched 449 required checks. All 36 Procedures lessons were earned through NPC dialogue,
followed by the master award from Burke or Declann. Each scenario checked the exact
ability set before training, after each lesson, after mastery and after revocation.
The client and server tables agreed on 15 skill boxes, 23 grants and 22 distinct commands.

| Scenario | Eastern start | Matched |
|---|---|---:|
| `jtl/lessons-storm` | 17:16:55 | 50/50 |
| `jtl/lessons-black-epsilon` | 17:31:13 | 52/52 |
| `jtl/lessons-inquisition` | 17:32:45 | 51/51 |
| `jtl/lessons-vortex` | 17:22:04 | 49/49 |
| `jtl/lessons-crimson-phoenix` | 17:23:32 | 50/50 |
| `jtl/lessons-smuggler` | 17:38:49 | 49/49 |
| `jtl/lessons-havoc` | 17:37:11 | 53/53 |
| `jtl/lessons-corsec` | 17:26:30 | 47/47 |
| `jtl/lessons-rsf` | 17:35:43 | 48/48 |

These are trainer checks. The scenarios stage squadron membership, XP, unrelated skills,
story checkpoints, referral flags and Kessel battle outcomes. They never grant Procedures
or mastery directly. A later prerequisite grant can fill in earlier skills automatically,
so every individual lesson must issue the learned-skill message and pass its immediate check.
A master award alone cannot pass the test.

Earlier runs missed Black Epsilon's third-mission training opportunity, Vyrke's display
name, Kaydine's introduction, Shamdon's package exchange, Viopa's separate menu and Arkon's
earlier battle checkpoints. The corrected scenarios follow those conditions without
changing the trainer scripts.

## Controlled damage checks

On December 12, 2026 at 17:12:43 Eastern, Testcodex passed all 20 required checks in
`jtl/damage-calibration` on `codex-power`. The probe used a repaired Z-95 with the original
slot 12 weapon. It temporarily fixed both damage limits to 40 and shield effectiveness
to 1.0, then called the production collision routine against a Hutt fighter. Incoming
hits used the shield routine directly, with 100 points for the absorption test and
eight points for the overflow test. All values below are measured, rounded to hundredths.

| Mode | Maximum speed | Outgoing shield damage | Shield loss on 40 incoming | Damage past 8 shields |
|---|---:|---:|---:|---:|
| Normal | 55.86 | 40 | 40 | 32 |
| Emergency thrust | 89.38 | 22 | 72.73 | 35.60 |
| Emergency shields | 30.72 | 22 | 25 | 27.20 |
| Emergency weapons | 30.72 | 64 | 72.73 | 35.60 |

Every mode returned to baseline after its 15-second window. Immediate reuse and reuse
after expiry were blocked. The next mode worked after the shared cooldown.
The initial thrust check missed by 0.01 because the expected speed was rounded from
the displayed base value. The repeat used the measured game value. These measurements
support keeping the provisional multipliers for playtesting. Player duel balance,
accuracy and time to kill still need separate assessment.

## Magazine and field service checks

On December 12, 2026 at 17:40:25 Eastern, Testcodex passed 27/27 in
`jtl/real-magazines` on `codex-lessons`. The fixture installed launchers on a Z-95,
bypassing crafting and certification. The pilot loaded game items through the normal
insertion command. The chaff launcher rejected missiles.

| Item | Loaded | After firing | After service and relaunch | Item range |
|---|---:|---:|---:|---:|
| Concussion Mk I | 9/9 | 5/9 | 7/9 | 508–853 |
| Chaff | 12/12 | 7/12 | 9/12 | 43–68 |

After combat the pilot landed and relaunched in a safe area. Cancelling cost nothing.
One 20-credit payment restored four rounds to the 80% limit rounded down per launcher.
Repeat service was refused. Both counts and item ranges survived another relaunch.
Guidance, diversion and graphical cockpit indicators remain untested.

The server now reads both ammo template formats and preserves the missile's maximum
damage. Field service requires a stopped ship, checks recent damage and nearby threats,
and ignores opponents that have left the zone or been destroyed. Earlier flights had
incomplete launcher setup and a generic service refusal. The refusal's cause was
unconfirmed. The revised checks report the specific reason.

At 17:41:39 Eastern the same pilot and sandbox passed all 43 required checks in
`jtl/special-systems`. Staged damage and ammo produced charges of 100 credits for
repair, 40 for reload and 140 for combined service. The wallet matched the three
payments and one cancellation. Redistribution conserved total component health.

## Two-client dogfight (December 12, 2026)

Testcodex and Testpcodex flew Z-95s on disposable restores of `codex-dogfight`.
The private fixture supplied launchers and opposing overt factions. Ordinary
client commands controlled flight, gunfire, emergency shields and missiles.
The probe recorded server outcomes without prescribing hits.

| Eastern time | Range | Chaff fired | Outcome |
| --- | ---: | ---: | --- |
| 19:25 | 86 m | 4 | Countered |
| 19:36 | 95 m | 4 | Hit |
| 19:36 | 95 m | 0 | Hit |

The expanded run passed 22 required checks. On the approach from 339 m the
attacker's capacitor rose from 44 to 124. Both ships landed one shot each,
then repeated the exchange with emergency shields active on the first ship.
Combined shields fell from 400 each to 203 and 201 respectively. The first
missile left the second ship with 6 combined shields. The first ship still
had 135 reactor and 150 generator health. A prior longer volley prevented
emergency power activation. A short approach also produced a missed opening
shot, so the scenario now allows 14 seconds to charge before firing.

These are close-range observations with partially depleted shield facings.
They do not establish hit rates, chaff effectiveness or survival time under
sustained fire. No balance parameters changed.

### Repeated free flights

Four fresh `codex-repeat` restores on December 12 used the same Z-95 pair
and the same sequence of shots. Three runs passed all 22 required checks.
The 20:08 run missed the first gunshot at 94 m before either missile could
launch. A 14-second pause after closing range does not guarantee a hit.

| Eastern | Range | With four chaff | Target shields before and after | Without chaff |
| --- | ---: | --- | ---: | --- |
| 20:01 | 93 m | Countered | 201 to 204 | Hit |
| 20:04 | 96 m | Hit | 200 to 4 | Hit |
| 20:11 | 99 m | Countered | 200 to 203 | Hit |

The source reactor and generator stayed at 135 and 150 through all three
gun exchanges. Small shield increases reflect recharge between readings.
Including the complete pair from 19:36, two of four shots met with chaff
were countered. All four control shots hit. The control always followed
the chaff trial at close range. This sample cannot separate effects of
range, firing order, shield facing or pilot movement. No tuning applied.

## Paired missile and PvP checks

On December 12, 2026 at 18:02:54 Eastern, Testcodex and Testpcodex passed
`jtl/paired-flight` on the disposable `codex-duel` server. All 23 required
expectations matched, with 24 passes including setup, no failures and no skips.
The server changes are in `e97ff08d7b` and the DevKit fixture is in `88861ea`.

**Projectile ownership.** One of two firing orders failed on the original server.
The map appended entries in firing order but used binary search to find a particular
ship's projectiles. Repeating the lookup after appending still failed for a lower
key and produced an invalid index in the first test revision. Sorted insertion
returns the correct index and preserves both ships' entries in either firing order.
This matters when looking up the target's countermeasures.

**Guidance.** Two players launched Z-95s. A private probe used the game’s Mk I
concussion missile data, 200 ms steps and the second player's ship as the collision
target. The missile hit a stationary ship and adjusted its path by 58 metres to
hit after a 60-metre lateral displacement. Equal-strength chaff at the target
diverted the missile. A countermeasure one point weaker, or one placed 500 metres
away, allowed a hit. These tests controlled placement and strength. They do not
establish real-time diversion probability, visual effects or cockpit lock behaviour.

**Damage.** The probe fed a 40-point collision to each player in turn. Each row
records shield loss. Only the first pilot used a power mode. The space factions
and overt status were staged, and the probe restored them after each reading.

| First pilot's mode | Damage to opponent | Damage to first pilot |
|---|---:|---:|
| Normal | 30 | 30 |
| Emergency weapons | 48 | 54.55 |
| Emergency shields | 16.50 | 18.75 |
| Emergency thrust | 16.50 | 54.55 |

The normal result reflects the existing 0.75 player combat multiplier. All three
modes returned to 30 in both directions after expiry. In every sample, the
Imperial friendly, Rebel friendly and non-overt controls lost zero shields.
The server now compares unsigned space faction IDs for both player ships.
A signed comparison could skip the Imperial ID, and ground affiliations did
not necessarily match space factions.

Emergency weapons gives a short offensive advantage when the other pilot cannot
return fire. In an equal exchange its user loses more shields than the opponent.
Emergency shields cuts incoming damage but also reduces outgoing damage. Keep
the current values pending free-flight duels with measured hit rates, maneuvering,
capacitor draw and time to disable. No balance coefficients changed in this pass.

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
