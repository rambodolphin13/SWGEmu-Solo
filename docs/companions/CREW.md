# Your ground crew

Run `/companion ready` before setting out. Add a name to check just one member. This report checks availability, wounds, role requirements, equipped weapon condition and certification, enabled care, usable medicine, missing doctor supplies and unavailable assignments. It never moves items. Open `/companion dashboard <name>` for more detail.

## Set up protection and care

Call the companions first. For a tank named Dara and a medic named Ren, try the following.

```text
/companion guard Dara Ren
/companion patient Ren me
/companion roles
```

Dara favors attackers threatening Ren. Explicit combat orders, stance and leash still apply. Ren treats your routine injuries first. Incapacitation and critical Health or Action injuries take precedence over that preference. The usual checks for treatment range, cooldowns, skills and supplies still apply.

Use `me`, another active companion's name, or leave the last word off to use a selected group member in the same zone. Use `off` to clear the assignment. These orders last for the current summon. Reassign after storing and calling someone back.

In the medic's **Behavior** menu, choose how to use supplies.

- **Emergency reserve** keeps 0, 1, 2 or 5 usable stim doses for incapacitation or a Health or Action pool at 25% or less. The medic can still use Tend Damage for routine care.
- **Auto resupply** starts off. Choose 2, 5 or 10 doses as the total to carry, including the reserve. Set this separately for each leader. A medic with Healing enabled and the right skill can take real supplies from that leader's main inventory. Stay out of combat and trade, within 7 m in the same room and in line of sight.
- The medic takes at most one whole eligible pack per check, choosing the largest one that fits. A five-dose pack stays with you if the medic needs two. Nested, nontransferable and unusable packs stay put. Each transfer produces a message.

## Save equipment

Store the companion and let any mission finish first. Equip the desired items through the gear menu. Keep the other set in that companion's main inventory.

```text
/companion loadout Dara save Patrol
/companion loadout Dara list
/companion loadout Dara equip Patrol
/companion loadout Dara delete Patrol
```

Each companion can keep six sets of held equipment and armor. Names are case-insensitive and accept 1–24 letters, digits, underscores or hyphens. Saving the same name replaces that preset. Deleting it leaves the items alone. A set remembers the exact items. If an item is gone, even an identical replacement requires saving again.

## Personalities and conversations

Cycle **Personality** in **Behavior**. Standard keeps the usual behavior and stays quiet. Other personalities occasionally reply to a matching order, at most once per minute while summoned.

| Personality | Behavior | Order that can prompt a reply |
| --- | --- | --- |
| Cautious | Keeps a larger safety margin for special moves | Retreat |
| Aggressive | Tries affordable damage specials more often | Focus |
| Protective | Looks for attackers threatening the leader or vulnerable allies | Hold |
| Independent | Favors a weakened enemy already fighting the party after role duties | Regroup |

Use `/companion bond Ren` to see the relationship and next chapter. Use `/companion talk Ren` to hear what has changed. Trust belongs to this pair of characters. Earning combat XP or medical XP for treating someone else can add one trust point per minute across both activities. Trust tops out at 100. The ranks are New recruit, Ally at 2, Trusted at 6 and Loyal at 12.

## Mission board

Use `/companion missions Ren` or **Send on a task** with a stored companion. Choose 30 minutes, 1, 2, 4 or 8 hours. You cannot call or play that character during the assignment. Open their panel to recall early. For the new missions, enough work earns partial XP on recall, with no trust or story progress.

| Assignment | Reward for successful completion | Base setback chance |
| --- | --- | --- |
| Hunting or Surveying | Usual rewards and 1 trust | 0% |
| Relay patrol | Combat XP and 2 trust | 0% |
| Clinic relief | Medical XP and 3 trust. Requires Novice Medic | 10% |
| Salvage escort | Double combat XP and 3 trust | 30% |
| The missing beacon | Combat XP and 4 trust. Requires 2 trust | 0% |
| Last transmission | Combat XP and 6 trust. Requires the first chapter and 6 trust | 0% |

A setback halves mission XP and awards no trust. Trusted lowers risk by five percentage points and Loyal by ten, down to zero. Each story chapter can be completed once per pair. Talk between chapters and after the rescue.

## Sandbox checks

Use a fresh private sandbox and the same codex tester throughout. Only in that sandbox, set `Core3.AccountCompanions.TaskTimeScale = 0.001` for the timed checks. Run the DevKit scenarios in order with `--sandbox` and `--as codex`.

1. Run `companion/guard` and `companion/loadouts`, then `companion/crew-check` to verify combat trust and save a starter preset.
2. Run `companion/crew-missions` and `companion/resupply` for the story and medical checks.
3. Restart the same sandbox and run `companion/crew-restart` to check persistence and remove the test preset.
4. Run `companion/crew-rewards` for the Medic requirement, risk reductions and reward reports.

The scenarios create test characters and items. Use a disposable sandbox. The standalone `tests/ground-combat.cpp` covers the target and personality rules.

### Verify random setbacks

Use a separate private sandbox with a fresh novice medic. Set `Core3.AccountCompanions.TaskTimeScale = 0.001` and `Core3.AccountCompanions.TaskRewardScale = 0.10` in its local config only. Small rewards keep the character below the XP cap. The server rolls its usual chances.

Run `companion/crew-setbacks` with `--sandbox <name> --as codex`. Each run sends the same character on five 30-minute Salvage escort jobs and reads the dashboard before and after each trip. From this directory, run the following command with the result directories in chronological order.

```text
python tests/check-mission-outcomes.py <first-run-directory> [more-run-directories ...]
```

A passing game scenario alone does not establish both outcomes. If the audit reports a missing outcome, repeat with the same medic and include all consecutive passing runs. The audit checks the displayed risk, actual XP balance, trust and return messages. A setback should pay half the usual amount with integer rounding and leave trust unchanged. Start over on a fresh sandbox if the character reaches its XP cap.

### Interrupt an equipment switch

Use a fresh kit marksman and a private build. From this directory, generate both fixtures in an empty scratch directory outside the source tree.

```text
python tests/loadout-faults.py <DevKit>/scenarios/companion/loadouts.json <scratch>
```

In a private Clang VFS overlay, map only the server's `managers/companion/CompanionLoadouts.h` to the generated header. Recompile `AccountCompanionManager.cpp`, link the sandbox server and run `<scratch>/loadout-failures.json` with `--sandbox <name> --as codex`. Never put this header in the checkout or deploy the test build.

The fixture requests an invalid destination arrangement at each of three moves in both directions. It checks that the real container operation actually detached the item, then checks original object membership, slot placement, encumbrance and maximum attributes after rollback. The final probe blocks the return to hand too. The item must be in the companion's inventory, the player must get a warning and the regular switch must work afterward. The original loadout scenario then tests the same-name replacement and cleans up the test items.

### Crash during companion rewards

The server commits dispatch to the local Berkeley DB `companion_tasks` before confirming it. At settlement it commits a plan with the work fraction reflected in XP and quantities, the setback decision, the exact resource spawns, and trust and chapter awards. The player, inventory, partial progress and paid sequence travel together in world saves. On login, replay starts with the first job beyond the saved sequence. This preserves consecutive assignments between saves. Entries known to be paid at first access after boot are compacted on a subsequent write. Keep this database with the same world backup. Never restore it independently.

A caught payout exception leaves the companion reserved. Up to three automatic retries run two seconds apart. Task status can retry later. Each retry checks the recorded XP and stack baselines before granting a missing reward. A full bag still limits collection. Trust and chapter updates use absolute targets. Existing assignments without sequence numbers are adopted at first settlement.

Use only an isolated disposable `codex-durable100` sandbox. This drill deliberately terminates its Core3 process without a shutdown save. Keep the test build away from live and other sandboxes. The fixture uses a human novice medic and brawler, the XP settings in `20261215-135003-pre-nge-stage`, `TaskTimeScale = 0.035` and `TaskRewardScale = 0.10`. Each 30-minute job takes 63 seconds. Use the same `--sandbox codex-durable100 --as codex` tester throughout.

1. Run `companion/payout-prepare` with the ordinary server. Verify both jobs are away. Check recent actions, then immediately stop that sandbox cleanly. Leave the saved database in place for the entire drill.
2. Run `python tests/payout-probe.py <private-build-directory>` from this directory. In the private build only, compile the generated `AccountCompanionManager.cpp` in place of the companion manager translation unit, using a Clang VFS overlay. Link and install the test server in the stopped sandbox. Wait until both assignments are due.
3. For each row below, start the same sandbox, check recent actions and confirm the test binary digest. In its private bin directory exclusively create a one-line `payout.cut` with the specified contents. Run `companion/payout-login`. The owner login resumes expired assignments. An interrupted client check is expected. Count a cut only if the matching row in `bin/log/payout-proof.tsv` ends in `cut`, the marker was consumed and the sandbox service exited with status 86. Stop the drill on any mismatch.

| File contents | Interruption |
| --- | --- |
| `Testcodexcare cleared` | After recording completion and clearing assignment fields |
| `Testcodexcare xp` | Combat XP credited, before trust |
| `Testcodexbrawl resource` | First hunting resource transferred |
| `Testcodexbrawl reported` | XP, resources, trust and report written in memory |

4. For the combined drill, start and verify the digest. Create the following one-shot files in the same private bin directory before logging in. These exceptions leave the process running.

| File | Contents |
| --- | --- |
| `payout.throw.xp` | `Testcodexcare xp` |
| `payout.throw.reported` | `Testcodexcare reported` |
| `payout.throw.resource` | `Testcodexbrawl resource` |

Run `companion/payout-recover`, save via a clean sandbox stop, start and run it again. Keep the trace with the second report. Run `python tests/check-payout-recovery.py <payout-proof.tsv> --combined`. This checks that the original task and starting balances returned between attempts, every resource is accounted for, and the last restart kept the same stacks by object ID without running the payout again.
For a crash-only control omit the three throw files and `--combined`. For a fresh exception-only drill skip the four exits and use `--exceptions`.

5. Separately, test an assignment without an intervening manual save. After checking recent actions, set the one-shot marker to `Testcodexcare reported` and run `companion/payout-timer`. Wait for the actual timer and verify the cut. Restart without a marker and run `companion/payout-story` to require one chapter advancement, 572 total Combat XP, six trust and a matching report. Keep the additional trace separately. Compare the result with the last completed world save.

6. After a successful story recovery, before saving, arm `Testcodexbrawl planned` and run `companion/payout-chain`. The brawler's patrol reaches its plan while the medic's second chapter has only a dispatch record. Verify the exit and run `companion/payout-chain-recover` after restart. Require both chapters in order, 858 Combat XP and 12 trust on the medic, plus one additional patrol on the brawler. Save the trace starting at the first beacon entry from step 5. Run `python tests/check-payout-recovery.py <story.tsv> --story` to verify replay order, XP, trust and the original hunt stack IDs.

If the dashboard shows a complete rollback to the prior patrol with the chapter available again, run `companion/payout-retry` without a marker and then `companion/payout-story`. Keep the failed recovery result and the uninterrupted control as separate reports.

The probe checks the absolute executable and working directory before acting. Its exit affects the server process, leaving the private database service running. The exception drill covers SWG-043. The timed story and dispatch drills cover SWG-100.

Before the fix the accelerated story mission rolled back to the previous patrol after the fifth exit (SWG-100). On 2026-12-15 the journal build recovered the story with 572 Combat XP and 6 trust, then recovered both chapters in order with 858 XP and 12 trust. The level-two brawler's patrol added 352 Combat XP to the 47 earned while hunting. All three original resource stacks survived. These tests cover six process exits and three caught exceptions, including a clean save after retries completed. The following drill covers a shutdown between an exception and its retry. Neither drill covers loss of the database itself.

### Shutdown save before automatic retry

Use a fresh, disposable `codex-save43` sandbox restored from `20261215-135003-pre-nge-stage`. Use `--sandbox codex-save43 --as codex` for every client run. The test needs the unmodified mission reward tables, a fresh medic and brawler, `TaskRewardScale = 0.10` and `TaskTimeScale = 0.012` in the sandbox only.

1. Run `python tests/payout-probe.py --shutdown-save <private-build-directory>` and build the private overlay as above. Verify the installed binary digest. Only the two test characters in this sandbox can trip the guarded probe. An injected exception schedules the real retry with a 180-second delay to allow a clean shutdown. Normal retries still use two seconds.
2. Before `companion/payout-prepare`, exclusively create `payout.throw.xp` containing `Testcodexcare xp` and `payout.throw.resource` containing `Testcodexbrawl resource` in the private bin directory. Wait for one `throw` followed by one `queued` per companion in `bin/log/payout-proof.tsv`. Do not log in again or collect reports yet.
3. Check recent actions. Stop only that sandbox cleanly. Verify both services stopped successfully and the trace did not advance during shutdown. A forced exit would discard the changes this drill is testing.
4. Start the same sandbox without markers. Run `companion/payout-recover`. Check recent actions, stop cleanly, start again and repeat the readback. Keep the complete trace with the final report and run `python tests/check-payout-recovery.py <trace> --saved-exceptions`.

The first recovery entry must already have the partial XP and original hunt stack ID. Settlement must skip the credited XP and add only the two outstanding stacks. The final restart must show the same reports, balances and stack IDs with no new grant callbacks.

On 2026-12-15 this passed 17 preparation checks and 11 readback checks on each of two restarts. The shutdown save committed 14 seconds after both exceptions. The medic retained 286 Combat XP. The hunter retained 47 Combat XP, 470 Unarmed Combat XP and the first 17-unit stack. Recovery granted 2 and 1 trust respectively, and all three hunt stacks retained their IDs across the second restart.
