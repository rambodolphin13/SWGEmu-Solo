# One named companion party

Call the companions you want and choose their roles in each device's **Behavior** window. Then use chat.

| Command | Effect |
| --- | --- |
| `/companion party save Dunes` | Replace this character's one preset with the 1–10 companions currently out. Empty, invalid or duplicate entries leave the previous preset intact. |
| `/companion party list` | Show saved members, fighting mode, tanking and healing. |
| `/companion party recall Dunes` | Call available members and reapply saved settings, including to members already out. The name is optional. |
| `/companion party delete Dunes` | Forget the preset. Leave current companions and group alone. |

Names accept 1–24 ASCII letters, digits, underscores or hyphens. Matching ignores case.
Use recall after travel or login to reapply the snapshot. There is no automatic summon.
Recall adds to the current group. It never removes a friend or an unrelated pet. Each call
checks group capacity and follows normal pet restrictions, including outdoor delays.
A zone change or logout ends the queue and cancels its pending outdoor call. A new login
can recall the party again. Finish a trade before calling a companion. Starting a trade
during the delay skips the call and leaves the trade open. If a companion stays out
but joins another group or fails to join yours, the server warns you.
For dismissal use `/companion store <name>` a second apart or repeat `/companion store all`
if the shared cooldown blocks a store. Check `/companion status` for the active fighting mode.

## Storage and deployment

The leader's PlayerObject holds one versioned screenplay value under
`account_companion` / `party_v1`. Entries carry character OID, first name, fighting mode,
leash, tank, specials, heal, rest, loot and gather. Recall matches the OID to a current
account companion device and checks both saved and pending character tables for this
account and galaxy. A name alone never selects a replacement. Restoring updates that
alt's normal behavior settings and the active AI cache. Core3 needs a rebuild.
No IDL, database migration, client asset or new command registration is required.

## Recall safeguards

- SWG-018. The pet timer signals readiness to the specific recall. Only that recall can
  finish the delayed summon, after checking its original session, zone, datapad device,
  pet, current account roster and group capacity. Ground and space departures cancel
  the matching timer before taking the travel snapshot. An initial roster lookup
  runs outside the owner lock. Before transfer, the owner, client, zone, ghost,
  pending recall, device, body and absence of a trade must still match.
- SWG-019, SWG-028 and SWG-029. Core3 uses the same per-character claim for
  summoning, task assignment and the login handler's character deletion. The
  reservation mutex covers only insertion and removal. A claimant checks for a
  published stand-in and holds its claim through publication or rollback.
  Preparation reads the roster again inside the claim, with the alt locked.
  A failed transfer or exception unwinds the links, world membership, active pet
  and device status. Task assignment rechecks the alt and ground zone under lock.
- SWG-020 and SWG-027. Cleanup, delayed calls and recalls lock the owner, pet,
  then device. Cleanup checks the association and stale reason again after the
  pet lock can release the owner. Device destruction owns the body deletion.
  Shared bodies are detached first. Call preparation tries the alt lock without
  dropping an earlier lock. Role restore releases the device and pet before
  waiting on the alt and then rechecks the session and association.
- SWG-021. Save and restore require an active pet in the owner's zone with both
  links intact. Save also checks that the preset survives encoding and decoding.
- SWG-022. A summon has one invitation and up to six one-second membership checks
  on the same support token. A wrong group warns even if the pet was grouped
  before the invitation. No member is evicted.

## Verification on 2026-12-13

Disposable `codex-g2`, slot 5, backup `20261213-150003-auto`. Core3's scratch unit runner
used the sandbox binary for `NamedCompanionPartyTest.*` (4/4, run 185505). Scenarios used
`swg test run <file> --sandbox codex-g2 --as codex` with temporary JSON outside DevKit.
The run prefixes below identify the recorded evidence in DevKit state.

| Run | Checks passed | Observation |
| --- | ---: | --- |
| 185005 g2-prepare | 3/3 | Tatooine and both datapad devices |
| 185140 g2-save | 10/10 | Empty save refused, two calls, Defensive saved and listed, changed to Passive, stored, safe logout |
| 185522 g2-restart | 3/3 | Both saved roles survived a server restart, then the active setting changed to Passive |
| 185526 g2-relog | 8/8 | Fresh login, Passive before recall, both summoned, Defensive confirmed in Behavior |
| 185603 g2-travel | 8/8 | Changed to Passive, traveled from Naboo to Tatooine, recalled both, Defensive confirmed in Behavior |
| 185540 g2-friend | 14/14 | Ordinary second player joined first, read group loot after recall and confirmed disband |
| 185657 g2-busy | 4/4 | Brawler still logging out, skipped by name, medic joined with Aggressive restored |
| 185714 g2-missing | 7/7 | Temporarily changed the sandbox brawler's galaxy, verified skip and medic restore, wrong-name protection, delete and empty list, then restored galaxy |

Selected runs total 57/57. Earlier attempts included 5 passes and 4 failures while both new alts
were finishing logout, 7 passes and one unconfirmed relog result from interleaved client output,
and an initial paired registration exit before assertions. All were rerun. Before the restart,
the first travel run passed 8/8 and the first completed friend run passed 15/15 including new-player setup.
The final build added a delayed-call capacity check and avoided repeated roster queries while waiting.

Coverage limits include a full 20-player group (unit boundary only), non-GM outdoor delays,
a second fully connected session on the same account, and actual character deletion.
The busy and missing fixtures cover the in-world and absent-roster branches without deleting an alt.

## Fix verification on 2026-12-13, disposable slot 7

Both runs used `codex-g2fix` restored from `20261213-150003-auto`. The pre-fix build used
the G2 files from `8309d92d91` in the existing WSL `~/biz-build` tree. The fixed binary
(`c58285b8`, SHA-256 prefix) used the same tree with just the G2 changes. These were
scoped Ninja builds, independent of the other server changes in the shared checkout.
The kit installed only Core3, with no script overlay. The first restore was removed
before the second was created. All times below identify DevKit runs in local time.

The 195746 outdoor interruption reproduced the defect in game, **3/5**. With the GM
ability off at Tatooine (5100, -5200), the server announced a 15-second pet call. The
tester re-enabled GM movement and traveled to Naboo (2200, 0). The brawler joined at
26,072 ms, 15,002 ms after that announcement. On the fixed build, 200633 passed **5/5**.
The tester waited through the deadline and verified the brawler was still stored.
The earlier point (3700, -4800) allowed immediate calls and cannot reproduce this delay.

Scratch `NamedCompanionPartyTest.*` went from **4/8** (195500) to **8/8** (200015).
The four new tests used adapters modeling the old decisions before the production
guards were wired in. Those failures describe the old logic in isolation. They do
not establish four independent in-game reproductions. The concurrency test holds two
threads at the check/publication gap, then checks release on failure and independent OIDs.
The other tests cover stale role targets, invalid saves and failed membership reporting.

| Fixed build run | Checks | Evidence |
| --- | ---: | --- |
| 200203 prepare, 200236 save | 3 + 10 | Datapad, empty save, two members, saved and changed roles, stores, safe logout |
| 200501 restart-passive, 200505 relog | 3 + 8 | Both saved roles survived restart, active Passive became Defensive on recall |
| 200547 friend, 200748 travel | 14 + 8 | Ordinary player stayed grouped, then Naboo to Tatooine with role recovery |
| 200834 duo, 200853 rapid | 7 + 6 | Two back-to-back requests and a burst of 13 commands, one completed party per run |
| 200911 outdoor | 7 | Two 15-second delays with GM ability off, repeat refused, both roles applied |
| 201005 disconnect, 201019 post-disconnect | 2 + 3 | New login before the timer expired, no late join and both devices stored |
| 201046 delayed-missing | 6 | Moved the brawler out of the sandbox galaxy after the delay began, skipped it, restored medic, reverted the fixture |
| 201158 busy, 201211 missing | 4 + 7 | Logging-out and absent brawler skipped, medic restored, wrong-name deletion refused, preset deleted and roster restored |
| 201508 simultaneous | 24 | Two logged-in characters on the same account, each with a one-brawler preset. Three synchronized rounds, one winner, one refusal and one server spawn record per round |

Selected results total **117/117** (original 57 plus 60 additional checks). Setup and
retries are excluded. The operator used `--as codex --sandbox codex-g2fix` on slot 7.
Local JSON fixtures and the two-client harness are under DevKit's ignored
`state/codex-g2fix/` directory. The concurrency harness uses a thread barrier before
writing both client commands. It verifies both clients' group-independent datapad
status after each round and stores the winner before repeating. The main character
won all three rounds. The scratch two-thread test forces the overlap independently
of network delivery.

Two travel attempts lacked one step result each. One back-to-back run lacked the
completion record. An early paired run mixed client log output into an assertion.
Runs were repeated with a pause before inspecting messages or exiting. Other setup
retries included a logging-out character and a refused pet call. Sandbox logs also
contained network-status parsing and SPRT appearance errors, with no observed
companion panic or deadlock.

Actual character deletion, a full 20-member group, deliberately corrupted devices
in a running world, and an admin-level-zero leader remain unverified. Outdoor tests
removed the tester's GM ability and confirmed the delay in chat. The group result
is a timed membership check and could report a late join under heavy server load.
No live validation or deployment.

## Re-review follow-up on 2026-12-13 Eastern

SWG-027, SWG-028 and SWG-029 supplement SWG-018 through SWG-022. All runs used
`--as codex --sandbox codex-g2fix2`, disposable slot 7, backup `20261213-150003-auto`.
The login deletion handler is part of the rebuild. The claim is local to one Core3
process, so a separate login service or direct SQL writer does not share it.

### Reproducing the reported failures

The first restore ran the same server-side fault injections against the G2 files
from Solo `74ba618b56` (binary `d444c0dc`) and the first patch (`f6bd2fb7`).
The scenarios used real server objects, task queues, transfers and player commands.
The local harness under DevKit's ignored `state/codex-g2fix2/` contains
`build.sh`, `inject.py`, `snapshot.py`, `deleted.py` and `g2-*.json`.
The injection only targets the scratch WSL build. Never ship that binary.
Run prefixes are local times in DevKit state.

| Scenario | Before | After | Assertion |
| --- | --- | --- | --- |
| g2-order | 203820 15/20 | 204230 20/20 | Five duplicate devices, each with its body held on another worker. The device must be unlocked when cleanup reaches the pet lock. Both cleanup and recall must finish. |
| g2-trade | 203616 3/5 | 204049 5/5 | Open a TradeSession during the announced 15-second delay. The trade must remain open and the brawler must stay stored. |
| g2-snapshot | 203758 1/3 | 204128 3/3 | Pause after the first positive roster read, change the saved galaxy, require a skip and no spawn, restore the row. |
| g2-fault | 203547 3/8 | 204032 8/8 | Force transfer to return false, inspect links and retry. Remove the active pet's owner link or the device's controlled body and require the old preset to survive. Complete a summon between the first task check and the alt lock. Only one may succeed. |
| g2-throw | 203737 1/3 | 204217 3/3 | Throw after the transfer and before status publication. Require cleanup and an immediate tracked retry. |
| g2-full | 203658 3/4 | 204145 4/4 | Construct a real group with a leader and 18 temporary NPCs. Delay pet acceptance to 2.4 seconds, verify 20 members and no false warning. |
| g2-wrong | 203716 2/3 | 204203 3/3 | Assign another group before the invitation and require a warning. |
| Total | **28/46** | **46/46** | Identical assertions on both binaries. |

Additional checks on the first patch included 204308 g2-stale **20/20** with a
450 ms pet hold and 204343 g2-snapshot **3/3** with the actual saved brawler row
copied to deleted_characters and removed after the first read. The row was restored
and verified. The SQL fixture bypassed the login packet. It does not prove the
full client deletion and same-name recreation flow. No deadlock was induced on
the old server. The failed checks measured the inverted lock order directly.

### Stronger contention and failure probes

A second restore used the same backup. Follow-up inspection found that device
destruction cascades to its body. Cleanup now delegates that delete exactly once
and detaches any shared body. The ground return from travel also takes the pet
lock before the device. Exceptions clear the matching pending recall.

- `inject2.py` held a duplicate's pet for 2.2 seconds and checked the **same pet
  OID** at recall's lock attempt. This matters because the first recall tick is
  1.2 seconds after the command. The 450 ms hold alone cannot establish overlap.
  In 205015 (`acd3b19f`) and 205504 (`bb238b4d`), both cleanup and recall finished
  all ten times, with no observed hang. The runs scored **23/25** and **24/25**.
  The three misses were attempts that did not reach the lock while the holder
  still owned it. Seven attempts demonstrably overlapped. The second run
  queued recall before creating the duplicate.
- Running the exception through party recall exposed another defect beyond the
  direct spawn test. 204955 **2/3** accepted a retry but skipped the summon.
  Restoring the stored faction and PvP flags on rollback gave 205449 **3/3**
  with a successful second recall immediately after the forced exception.
- Scratch `NamedCompanionPartyTest.*` reported **8/8** before and **9/9** on
  the final clean binary. The new test uses the production claim entry point,
  checks rejection of two concurrent claimants and retries after an exception.
  The runner used DevKit's isolated unit script with the sandbox as the source.
  Its optional .gitignore was absent. The full JSON report listed nine completed
  tests with zero failures or errors.

### Clean build and gameplay rerun

Scoped Ninja rebuild in `~/biz-build/MMOCoreORB`, SHA-256
`5555eb5e64e4dbd1c09828e5eef17c5b5d17682ae6c13791a5d23473092506e2`.
Verified all scoped files, including unmodified GroupManager.cpp, against the
checkout after removing the test injections. Only Core3 was installed in the
sandbox. No script or asset overlay. Local evidence is under DevKit state.

| Clean run | Checks | Result |
| --- | ---: | --- |
| 205735 prepare, 205745 save | 3 + 10 | Both devices present, party saved, roles changed, safely logged out |
| 210049 restart-passive, 210057 relog | 3 + 8 | Saved roles survived restart and restored on recall |
| 210128 friend, 210231 travel | 14 + 8 | Human group and loot preserved, roles restored after return from Naboo |
| 210152 interrupt | 5 | Travel during delayed recall left the brawler stored |
| 210255 duo, 210318 rapid | 7 + 6 | Repeated commands produced one recall |
| 210337 outdoor | 7 | Both outdoor delays and role restoration |
| 210434 disconnect, 210448 post-disconnect | 2 + 3 | Disconnect during delay, no late spawn after login |
| 210728 delayed-missing | 6 | Brawler removed from galaxy during delay, medic still restored |
| 210842 busy, 210902 missing | 4 + 7 | Logging-out and absent members skipped, preset deletion checked, roster restored |
| 211016 simultaneous | 24 | Three paired recalls dispatched 15, 0 and 0 ms apart. Main won all three. The server logged one body per round at 21:10:40, 21:10:48 and 21:10:56. |
| Original suite | **117/117** | All 57 loop checks and 60 additional recall checks matched. |

Two additional clean runs brought the gameplay total to **145/145**.

- 210626 [g2-realtrade](tests/g2-realtrade.json) **9/9**. Both clients opened
  the trade nine seconds into outdoor recall. The recall refused to spawn and
  finished. The other client received the seller's acceptance and could cancel.
  The brawler remained stored.
- 211149 `taskrace.py` **19/19**. Two characters on the same account competed
  for one brawler. Dispatch gaps were 0, 203 and 203 ms. Summon won twice,
  hunting once. Each losing command received a refusal. Both clients checked
  state and the winner released the brawler before the next round.

The totals count complete reruns once. At 205706 only two of three preparation
results were available on the client stream (SWG-023). A 500 ms pause gave the
complete 205735 run. At 210515 the first trade ended about ten seconds after it
opened, before the recall deadline (4/5). The rerun opened it later. At 211102
the task driver marked the event stream after the menu response and missed the
duration dialog. Moving the mark before selection allowed all three races.

The sandbox log scan found no deadlock, panic or companion errors. The sandbox
was stopped and removal verified at 21:14 Eastern. No live or combined build
was tested. A full group of human players, a join delayed beyond the six
one-second checks, and deletion via a real login client remain unverified.
