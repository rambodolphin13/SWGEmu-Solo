# Ground companion roles and training

SWG-077, SWG-085, SWG-087, SWG-089, SWG-090 and SWG-091 · Private server tests · December 15, 2026

Use `/companion roles` to see what your active companions are doing. During a fight, each line includes the current target and distance in metres. A medic can also be a tank, a ranged fighter or a melee fighter.

## Set up the party

See [Managing a ground party](PARTY-MANAGEMENT.md) for the dashboard, specialization choices, gear advice and optional doctor treatments.

- **Tank** — Turn on Tanking under Behavior for a companion with a learned threat ability. The tank looks for enemies attacking nearby group members, even when an ally has stopped fighting back. It protects whoever has the lowest fraction of health. The owner gets a slight preference on close calls. The tank avoids pulling an enemy off another account companion that is already tanking.
- **Ranged** — Equip the companion through Gear and inventory. Outdoors, a ranged companion without tank duty tries to leave room between itself and the enemy. It aims for about 10–16 metres, adjusted for its equipment, and tolerates a three-metre gap before backing up again. It uses ordinary pathfinding and skips the backstep if the destination exceeds the owner's distance setting or involves a steep drop or climb. Indoors it uses normal combat movement.
- **Medic** — Enable healing and give the companion medicine it can use. A medic first looks for an incapacitated ally it can stabilize, then anyone at or below 25% of recoverable health or action. Revives, bleeding and cures come before routine injury care. The personal **Heal at** setting applies to routine care and defaults to 80%. Wounds reduce the recoverable pool. Injury stims cannot repair wounds or treat a Mind-only incap.

The medic checks the patient's condition and its own supplies again before spending a charge. A brief patient cooldown gives other medics a chance to move on. A companion that knows Tend Damage can still help without a suitable stim. **Gear and inventory** shows remaining charges on carried medicine. A stim, cure pack or revive kit leaves the stored character's inventory when the medic uses its last charge.

[Ground orders](GROUND-ORDERS.md) still take precedence. Hold and retreat suspend attacks. Focus selects the enemy for the party. Regroup resumes normal behavior. A nearby medic can still help while holding.

## Check medical supplies

Open a companion's panel before calling them, or use `/companion roles` to check the active party. A Doctor might show `Medic | Heal at 80% | Stims 4 | Tend Damage | First aid | Revives 2`. If automatic healing is disabled, the line starts with **Healing off**. Turn it back on under **Behavior**.

The numbers count doses across the character's usable packs. A pair of two-charge stimpacks gives four doses. The count excludes items inside bags, packs above the character's medicine skill, and pet, droid and ranged stims. A stim that can heal both Health and Action counts once. The actual treatment still depends on which pool is hurt, distance, Mind and cooldowns. Only learned treatments appear. First aid and Tend Damage need no packs.

When a companion uses the last dose of a kind, you get one message naming the companion and what ran out. To resupply, store the companion, open **Gear and inventory** and give them medicine. Reopen the panel to check the new total.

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
| `companion/multi-attacker` | The owner and the injured marksman are each under attack. Hold stops the marksman from fighting back. Regroup releases the tank, whose first action targets the marksman's attacker. Focus then directs it to the owner's attacker. |
| `companion/competing-medics` | Two medics split two injuries. On the last doses they first see only one patient. The second medic still has a dose for the next injury. Both packs go from two charges to one to absent. |
| `companion/training-stale` | Keep a confirmation open while calling the student, while dropping to 999 credits, and while completing another copy of the same lesson. The owner pays exactly once. |
| [Combat decisions](tests/ground-combat.cpp) | Standalone C++17 assertions for health fractions, tank exclusion, spacing, leash and coincident positions. |

### Check the three party scenarios

Use a fresh sandbox with default behaviors, an untrained `study` brawler, a tester with at least 1,000 credits and no generated Small Stimpacks. The scenarios create their alts. Run from the project root with the rebuilt server and headless client. Supply your own `$actor`, `$sandbox` and `$clientRoot`. The last command takes the three report directories printed by the runner.

```powershell
$env:SWG_ACTOR = $actor
DevKit/swg.cmd test run companion/competing-medics companion/multi-attacker companion/training-stale --sandbox $sandbox --client-root $clientRoot --as $actor
python -B SWGEmu-Solo/docs/companions/tests/check-party-events.py $medicRun $tankRun $trainingRun
```

The [event checker](tests/check-party-events.py) verifies the tank's actual target IDs, the treatment order and inventory counts, and the confirmation page IDs, balances, XP and skill points. An opening taunt can draw attention before any damage text or role report appears. The headless client's `combatAction` event records the first defender of a targeted action. The training test uses `since: mark` with a named SUI match to answer a dialog left open across commands.

The training scenario changes the sandbox tester's cash and bank balances temporarily, then restores both before answering the duplicate. The student keeps the lesson. Use a fresh restore to repeat it or recover from an interrupted run.

## Private results

The final build `c77ed90c37a6` on `codex-roles77` passed 61/61 gameplay checks with the provisioned characters. Each replay used the corresponding DevKit 426c40e steps with character names filled in. Roles passed 23/23, triage 22/22 and progression 16/16. The ranged companion moved from 3 to 13 metres. The owner's cash went from 1,909,000 to 1,908,000 with no bank change. The novice spent two skill points and went from 2,000 to 1,000 Unarmed XP. The decision fixture passed 19/19 and a separate isolated routing check passed 7/7 with test doubles.

A separate restart check passed 6/6. The companion panel still showed Unarmed II with 1,000 of 5,000 XP. Unarmed I was no longer offered. The owner's balances persisted, and the trained companion could be called, checked with `/companion roles` and stored.

On `codex-party77`, a second fight with Tanking switched off passed 32/32 checks. The same brawler assisted the owner against the dewback. With Tanking on, the first taunt targeted the bantha attacking the injured marksman. A later role report could already show the dewback.

Holding the marksman again during the fight exposed a separate problem. The bantha kept attacking the marksman after the marksman's own target list emptied. The tank only saw the dewback. With the incoming threat check, that case went from 34/35 to 35/35. The variant with the marksman fighting back passed 31/31.

Before the inventory fix, both stims remained visible with zero charges until server restart. Both call orders passed 48/48 after the fix, including a 550 ms stagger on the second call. The inventory check after restart passed 5/5. [Cure and revive checks](#cures-and-revives) cover the other packs.

A separate C++ stress check gave two medics the same injury assessment and one dose each. It used the actual assessment, healing and medicine-lock methods with test doubles for the engine, inventory, patient and cooldowns. In 2,000 synchronized trials each patient received one heal. Only the treating medic used a dose, paid the Mind cost and earned XP. With the patient cooldown omitted in the test harness, both medics spent a dose in all 250 control trials.

### Fresh restore on December 15

Server `3bf84cb5c2de` included `c4a7966a6c` and `f4ccdedd8b`. The test client included `20df2fede8`. DevKit `5d5f90c` ran against a fresh copy of `20261215-135003-pre-nge-stage` in `codex-party77`. All three event audits passed. The runner reported 120 checks passed, including 119 matched required expectations.

| Scenario | Passed | Evidence |
|---|---:|---|
| Competing medics | 48/48 | The opening treatments came 73 ms apart. The medics treated different patients in each round. Neither pack remained. |
| Multiple attackers | 35/35 | The held marksman had 68% health. The brawler targeted the bantha 418 ms after regroup. It then acted on the dewback under focus. |
| Stale confirmations | 37/37 | Four distinct confirmation pages. Calling the student and dropping to 999 credits both blocked payment. The newer of two quotes spent 600 cash, 400 bank, two points and 1,000 XP. The older one could not buy the lesson again after funds were restored. |
| Separate restart probe | 9/9 | The student kept Unarmed I, the two-point deduction and 1,000 remaining Unarmed XP. Both original owner balances and both empty medicine slots persisted. |

### Cures and revives

Use a fresh disposable ground sandbox with room for two new Doctors. These checks give the alts skills and medicine, apply timed effects and kill the sandbox tester three times. The last death uses GM recovery as a control. Restore the sandbox before repeating the pair.

Use a matching server and headless client. Run from the workspace root with the same tester throughout. Set `$reviveRun` and `$cureRun` to the two result directories printed by the first command.

```powershell
$env:SWG_ACTOR = $actor
DevKit/swg.cmd test run companion/revive companion/cures --sandbox $sandbox --client-root $clientRoot --as $actor
python -B SWGEmu-Solo/docs/companions/tests/check-party-events.py $reviveRun $cureRun
DevKit/swg.cmd backup sandbox stop $sandbox
DevKit/swg.cmd backup sandbox start $sandbox --wait
DevKit/swg.cmd test run companion/medical-restart --sandbox $sandbox --client-root $clientRoot --as $actor
```

**SWG-090**. A successful companion revive used to leave the cloning request open. The next death closed the old dialog just before opening a new one. Checking only the window type gave a false pass. The headless client saves the opening page ID with `pageVar` and records the server's `suiClose` event. Each revive must dismiss that exact page before the tester walks away.

Private server `6e01b46156aa` with Solo `45577239d2` and headless client `8ad859088a` used the December 15 pre-NGE snapshot. The event checker rejected the original stale-dialog trace and 17 modified traces.

| Scenario | Passed | Observed result |
| --- | ---: | --- |
| Cures | 53/53 | Healing stayed off for three seconds of bleeding. After enabling healing, first aid stopped it without spending medicine. Two poison effects and two disease effects ended within four seconds each. Only the matching pack lost a charge. |
| Revive | 30/30 | Two revives 9,994 ms apart closed the correct dialogs. The tester walked after each. After the cooldown and with the kit depleted, the third death required GM recovery. |
| Medical restart | 7/7 | After a server restart, the stored Doctors still had no spent packs. Comparing the reports showed all nine inventory rows for each Doctor were unchanged. The reviving Doctor kept 3,674 Medical XP. |

### Medical supply checks

On a fresh ground sandbox with room for a novice medic and two Doctors, run these checks with a matching headless client and server. Use the three scenario report directories for the audit. As above, the revive scenario deliberately kills the sandbox tester.

```powershell
$env:SWG_ACTOR = $actor
DevKit/swg.cmd test run companion/medical-supplies companion/revive companion/cures --sandbox $sandbox --client-root $clientRoot --as $actor
python -B SWGEmu-Solo/docs/companions/tests/check-party-events.py $supplyRun $reviveRun $cureRun
```

SWG-091 on private server `c1c3f2d51893`, Solo `43ddabc12a`. The event audit also rejected 12 altered traces with missing, early or repeated warnings.

| Scenario | Passed | Observed result |
| --- | ---: | --- |
| Medical supplies | 46/46 | Two two-dose stims yielded four heals and one warning. A seven-dose Small Stimpack E and a three-dose resuscitation kit were beyond the novice's skills and stayed untouched. After Tend Damage the stored panel showed five replacement doses and a 65% healing threshold. |
| Revive | 35/35 | Two doses, one dose, zero. The only warning came with the second revive. |
| Cures | 63/63 | Healing off kept stock visible. First aid spent no medicine. Each type of cure ran out separately and generated its own warning. |
