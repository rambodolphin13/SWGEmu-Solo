# Ground companion roles and training

SWG-077 · Private server tests · December 15, 2026

Use `/companion roles` to see what your active companions are doing. During a fight, each line includes the current target and distance in metres. A medic can also be a tank, a ranged fighter or a melee fighter.

## Set up the party

- **Tank** — Turn on Tanking under Behavior for a companion with a learned threat ability. The tank looks for enemies attacking nearby group members and gives priority to whoever has the lowest fraction of health. The owner gets a slight preference on close calls. The tank avoids pulling an enemy off another account companion that is already tanking.
- **Ranged** — Equip the companion through Gear and inventory. Outdoors, a ranged companion without tank duty tries to leave room between itself and the enemy. It aims for about 10–16 metres, adjusted for its equipment, and tolerates a three-metre gap before backing up again. It uses ordinary pathfinding and skips the backstep if the destination exceeds the owner's distance setting or involves a steep drop or climb. Indoors it uses normal combat movement.
- **Medic** — Enable healing and give the companion medicine it can use. A medic first looks for an incapacitated ally it can stabilize, then anyone at or below 25% of recoverable health or action. Revives, bleeding and cures come before routine injury care. The personal **Heal at** setting applies to routine care and defaults to 80%. Wounds reduce the recoverable pool. Injury stims cannot repair wounds or treat a Mind-only incap.

The medic checks the patient's condition and its own supplies again before spending a charge. A brief patient cooldown gives other medics a chance to move on. A companion that knows Tend Damage can still help without a suitable stim.

[Ground orders](GROUND-ORDERS.md) still take precedence. Hold and retreat suspend attacks. Focus selects the enemy for the party. Regroup resumes normal behavior. A nearby medic can still help while holding.

## Train a companion

1. Open **Progress and training** in the companion window or use `/companion progress <name>`. You can inspect progress while the companion is out. The window shows available skill points and the XP needed for each eligible lesson.
2. Look for **Ready**. The character has the prerequisites, XP and skill points for that lesson. Your own credits are checked separately when you confirm.
3. Finish combat and use `/companion store <name>`. The companion must be offline, in the datapad and free of assignments.
4. Select the lesson and check the price. Cancel to leave everything unchanged. Confirm to spend the companion's XP and skill points and pay the trainer from your credits. Call the companion again to use its updated abilities.

Training uses the existing ground trainer lists and the character's real skills. Combat, healing and work continue to award their usual XP. There is no second XP pool. The menu covers selected ground professions with positive XP costs and excludes Force, space, quest and administrative skills.

## What changed in combat XP

Previously both ground damage paths labeled all pets' damage as Creature Handler activity. A brawler could earn general Combat XP without advancing Unarmed. The server now records the discipline for each hit by an account companion, including Unarmed when the stand-in uses its default attack. Changing equipment before the enemy dies does not rewrite earlier hits. This applies to future fights. Old rewards are unchanged.

## Reproduce the checks

Use a disposable sandbox, a funded tester and a fresh novice for the progression test. Triage needs a tester with no recent incapacitations. A third incap can cause death instead. The scenarios create real characters and the training test spends credits. Run each with the DevKit test runner, the sandbox name and your tester identity.

| Test | Evidence to inspect |
|---|---|
| `companion/roles` | The enemy attacks the owner first, turns to the tank after regroup, and the marksman moves away and earns pistol XP. |
| `companion/triage` | The medic ignores a wound-only deficit, treats action damage, stabilizes a health incap and earns Medical XP. |
| `companion/progression` | Check the owner's two balance windows in the event log. Canceling is free. One confirmed lesson costs 1,000 credits, 1,000 Unarmed XP and two points. The next window offers Unarmed II. |
| [Combat decisions](tests/ground-combat.cpp) | Standalone C++17 assertions for health fractions, tank exclusion, spacing, leash and coincident positions. |

## Private results

The final build `c77ed90c37a6` on `codex-roles77` passed 61/61 gameplay checks with the provisioned characters. Each replay used the corresponding DevKit 426c40e steps with character names filled in. Roles passed 23/23, triage 22/22 and progression 16/16. The ranged companion moved from 3 to 13 metres. The owner's cash went from 1,909,000 to 1,908,000 with no bank change. The novice spent two skill points and went from 2,000 to 1,000 Unarmed XP. The decision fixture passed 19/19 and a separate isolated routing check passed 7/7 with test doubles.

A separate restart check passed 6/6. The companion panel still showed Unarmed II with 1,000 of 5,000 XP. Unarmed I was no longer offered. The owner's balances persisted, and the trained companion could be called, checked with `/companion roles` and stored.

The group priority math has standalone coverage. A fight with several simultaneous attackers, competing medics using their final charges and a training confirmation left open during a summon still need gameplay checks. The headless client's next command moves its event cursor past the old dialog.
