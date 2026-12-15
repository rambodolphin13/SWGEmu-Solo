# One named companion party

This document describes the original version 1 slot. For the current five slots and the version 2 role settings, see [Save different crews](GROUND-ORDERS.md#save-different-crews).

Call the companions you want and choose their roles in each device's **Behavior** window. Then use chat.

| Command | Effect |
| --- | --- |
| `/companion party save Dunes` | Replace this character's one preset with the 1–10 companions currently out. Empty, invalid or duplicate entries leave the previous preset intact. |
| `/companion party list` | Show saved members, fighting mode, tanking and healing. |
| `/companion party recall Dunes` | Call available members and reapply saved settings, including to members already out. The name is optional. |
| `/companion party delete Dunes` | Forget the preset. Leave current companions and group alone. |

Names accept 1–24 ASCII letters, digits, underscores or hyphens. Matching ignores case.
Use recall after travel or login to reapply the saved settings. The preset does not summon
members at login. Companions who were already out when you changed planets return separately.
Ground travel starts recalling them after loading and spaces the calls 1.25 seconds apart.
Outside a city or camp, each companion can also require the normal 15-second call timer.
A second trip cancels pending recalls from the first trip.
Recall adds to the current group. It never removes a friend or an unrelated pet. Each call
checks group capacity and follows normal pet restrictions, including outdoor delays.
A zone change or logout ends the queue and cancels its pending outdoor call. A new login
can recall the party again. Finish a trade before calling a companion. Starting a trade
during the delay skips the call and leaves the trade open. If a companion stays out
but joins another group or fails to join yours, the server warns you.
Use `/companion store <name>` for one member or `/companion store all` for the group.
The group command spaces dismissal requests 1.25 seconds apart. Allow about four seconds
for four members. Stay in the same zone and wait before issuing another pet command.
Normal combat and cooldown restrictions apply. Check `/companion status` to see who
is back in the datapad. Storing companions leaves the saved party intact.
The group command also cancels unfinished travel and party calls. If you give a new pet
command during dismissal, the shared cooldown can leave another companion out.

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

## Round 3 authorization and recovery | 2026-12-13

This change needs a Core3 rebuild. No IDL, database schema, TRE or live service
change. The runtime scope expands beyond the earlier seven-file list. Include
the login handler, login CharacterList, ObjectManager, AccountCompanionManager
(.cpp and .h), CompanionSummon, PetControlDeviceImplementation, CallPetTask
and StorePetTask.cpp. Keep the previous NamedCompanionParty helper in place.

### What changes for players

* A delayed summon checks the current private building, pet restrictions,
  enclave and faction again before transfer. A companion timer belongs to the
  original session and zone. Ground and space departures cancel it even on a
  round trip. Ship interiors keep the existing exception.
* Store on an orphaned device clears its stale out flag. It never calls a pet.
  The server locks the owner, body and device, checks both directions of the
  association, the world and active list, and refuses to repair a published or
  reserved companion. A normal Store removes the publication after detaching
  the body. Publication contains only character, device and body IDs. No
  manager lookup can load a device or sample its unlocked status.
* A verified deletion record takes precedence over saved and dirty rows for
  that galaxy and OID, including after physical cleanup. Login removes both
  sources. A save uses the original batch of IDs and selects only surviving
  dirty rows at commit. A repeated save after interrupted cleanup cannot
  resurrect a tombstoned character. No cross-table transaction is assumed.
* Deletion is refused while a ground companion is published or a claim is
  held. A published away task does not prevent deletion. Deletion forfeits
  uncollected rewards. Settlement rechecks the roster under a claim and
  leaves task data intact on lookup failure. Boarding snapshots each eligible
  seat under a claim. Deleting an already stored crew member allows the
  current flight's snapshot to finish. New flights and ground calls require
  fresh authorization. The claim is local to this Core3 process.
* SWG-022 remains an accepted P3 timing risk in this scope. GroupManager's
  invite and join APIs both return void. Its delayed pet job retains only
  the target and provides no completion callback. If the same active,
  ungrouped incarnation is still waiting at the sixth one-second membership
  check and the queued join subsequently succeeds, the player can see a
  warning followed by success. A wrong group can trigger an earlier warning.
  The checks do not retry the invite or remove anyone.

### Reproduction

Disposable codex-g2fix3, slot 7, backup 20261213-150003-auto. Windows DevKit
tester codex, WSL Ninja in ~/biz-build. Baseline 53b21492ce and temporary
probes in the WSL build only. Tester setup revives and stands the player.
Scratch tests use isolated databases. Four before-only adapters model the
missing predicates, SQL guard and unpublication. The old binary had no such
helpers. The scratch tests alone do not reproduce a server race.

The house probe places a private player house, teleports the player into
cell 1 in the same zone, proves the private parent and pending call, then
checks the world, active list and publication after the deadline. Store uses
radial 59 on an account device and a second faction-pet fixture with companion
ID zero. Both start with status 1 and no active body. The ordinary fixture
exercises the ordinary control path with a synthetic body. Publication probes
count the actual weak-resolution site. They do not induce an expired-object
reload or prove a deadlock.

The SQL driver promotes a tester row and interrupts dirty cleanup with a
MariaDB SIGNAL. It pauses recall after the first positive roster query,
inserts the deletion record with db_deleted already set to protect the test
object, removes the saved copy and deliberately retains the dirty row.
It checks recall and the final roster predicate, replays promotion, and
restores the tester in a finally block. The login-list SQL is also exercised
against a synthetic OID in dirty-only and overlapping rows. These are sandbox
SQL fault fixtures, not a delete packet through the login client.

### Initial results on the disposable copy

| Check | Before | After |
| --- | --- | --- |
| Scratch NamedCompanionPartyTest | 9/13 with adapters | 13/13 |
| Same-zone private house | 220051 3/4, joined inside | 220400 4/4, stayed stored |
| Dirty row and tombstone | 220131 1/4, joined, replay inserted 1 | 220438 4/4, replay inserted 0 |
| Store in town | 215542 2/4 | 220501 4/4 |
| Store outdoors | 215602 2/4 | 220515 4/4 |
| Publication lookup | 215311 1/2 | 220346 2/2 |

The baseline probes used 7e6e3bc4 and 202cdbc0. The patched instrumented build
29d2d655 preceded the login-list filter. The separate list SQL test found
both types of tombstoned row before and neither afterward. A real Core3
shutdown save and restart promoted only the synthetic control, left the
deletion record, and emptied both dirty rows. The driver removed the fixtures.

The previous seven instrumented scenarios matched **46/46** on 29d2d655.
Fault 220529 8/8, trade 220546 5/5, snapshot 220625 3/3, full 220643 4/4,
wrong 220700 3/3, throw 220714 3/3, order 220727 20/20. Separate stress runs
220807 and 220852 scored **23/25 and 24/25**. All ten cleanup and recall
pairs completed. Seven reached the same body OID during the 2.2-second lock
hold. Three missed that overlap. No deadlock was reproduced.

Excluded setup attempts include an alt still logging out, a cell-zero probe
(the first valid house cell is 1), a recall refused before its delay and a
missing client event at 220023 (SWG-023). The scored runs require all setup
assertions, including the actual pending call inside the private house.

Normal clean logout and character selection both queue automatic stores.
In 221142 and 221403 neither stale flag survived to the inspection. Disabling
only the outgoing cleanup (2ef1948a) still gave 2/4 each in 221708 and 221854.
The final fault build 4b6278bb suppressed StorePetTask's status reset during
both shutdown and login. The actual radial repair code was unchanged.
Town 221909 seed 2/2 then 222038 restart **4/4**, outdoors 222049 seed 2/2
then 222219 restart **4/4**. Both stale devices were observed after each
restart before requesting Store, followed by status zero with no active body.
These tests establish recovery from an injected persisted orphan. They do
not establish that a normal restart creates one.

The clean build aee7b2be includes the login-list filter and excludes all
instrumentation. All scoped WSL inputs matched the checkout after line-ending
normalization. Scratch NamedCompanionPartyTest passed 13/13.

An additional direct (non-party) travel run 222354 passed 5/5. The tester
left Tatooine during the delay, arrived on Naboo and the brawler stayed
stored. The clean run used the previously created brawler and medic, restored
the Passive starting setting in 222441 and counted only required matches.
The first paired trade 223105 scored 4/5. Both clients recorded cancellation
about one second after opening, five seconds before the summon. The peer
also had a pending pet delay. The next run waited longer after positioning
and opened trade ten seconds into recall. The first delayed roster removal
223205 scored 5/6 because the tester was still out of GM mode and the scene
check failed. Run 223406 matched a generic skip while the brawler was still
logging out. The rerun required the specific unavailable response.
The stricter 223605 run failed 5/6 while the brawler remained logged in.
The 223455 trade matched 9/9 using the medic's delay. After a clean sandbox
restart, 223823 matched the delayed brawler's unavailable message and restored
the medic. Trade 223912 matched **9/9** with the brawler available. The trade
was open when recall refused to spawn. The peer saw acceptance and canceled
afterward. Both staged galaxy changes were reversed.

| Clean suite run IDs | Required matches |
| --- | --- |
| 222431 prepare, 222448 save | 3 + 10 |
| 222701 restart-passive, 222708 relog | 3 + 8 |
| 222726 friend, 222755 interrupt, 222833 travel | 14 + 5 + 8 |
| 222855 duo, 222914 rapid, 222932 outdoor | 7 + 6 + 7 |
| 223026 disconnect, 223040 post-disconnect | 2 + 3 |
| 223823 delayed-missing, 223338 busy, 224010 missing | 6 + 4 + 7 |
| 224102 simultaneous recall | 24 |
| Original suite | **117/117** |

Run 224102 gave one winner per round in all three simultaneous recalls.
Run 224147 added **19/19** task-versus-summon checks. Summon won twice
and hunting once. The paired trade and task runs bring the original 117
to 145/145. The [non-party travel case](tests/g2-direct-travel.json) adds
five more checks. The original scenario files and temporary drivers are
in the local DevKit state directory codex-g2fix3. No probes ship in Core3.

Still unverified are a real login-client deletion during save, same-name
recreation, separate server processes, deletion during active task settlement
or an existing flight, a real faction change during a delay, and group
acceptance delayed past the warning. The roster and flight policies above
are implementation decisions for owner review. No live changes or push.

## Round 5 login deletion fix | 2026-12-14

The round 4 review (NO-GO, SWG-035) found that the deletion handler trusted a
row count read after `MySqlDatabase::executeQuery` had released the connection
lock. `ResultSet` asked libmariadb for the connection's current count, so a
statement another thread ran on the same pooled connection in between replaced
it. A character that existed only in `characters_dirty` could then be reported
deleted, lose its only row and get no deletion record.

`server/db/ResultSet.h` now copies `mysql_affected_rows` and `mysql_insert_id`
in its constructor, which runs while `executeQuery` still holds the lock. This
fixes the cause for every caller (the login handler, `PlayerManager` and
`DatabaseCommand` counts, account and bug-report insert IDs) without another
query or a schema change. Verifying the full deletion record before cleanup
would also have closed the login case, but costs a read on every delete and
leaves the other callers exposed. Rebuild only, no IDL, SQL or script change.

Tests are in [tests/round4](tests/round4/README.md), section Round 5. On the
disposable restore claude-g2fix5 (slot 7, backup 20261213-150003-auto):

| Check | 1a2bdd4e9a database code | Fixed |
| --- | --- | --- |
| reuse.py probe in real Core3, forced statement on the same connection | dirty-only reply 0, rows 0/0/0; saved count lost | 2/2, rows 1/0/0 and 0/0/1 |
| native/run_native.sh, real `ResultSet.h`, two threads, isolated MariaDB | 0/3 | 3/3 |
| packet_test.py, real delete packets through the login server, clean build | not run | 23/23 |

The packet test made Testclaudereuse through the kit, saved it and found it in
`sceneobjects.db`. A delete sent before account login and one for another
account's character were refused with rows unchanged. Its own delete was
acknowledged with a record and no saved or dirty row, the next login no longer
listed it and a repeated packet was answered from the record. The purge task
marked the record, the creature was gone from `sceneobjects.db`, the same name
was made again with a new ID, saved, and logged in after a restart.

Existing suites on the same sandbox: round 4 decision 5/5 twice, settlement
6/6, faction 2/2, contents 3/3, names 4/4 and final rows; instrumented 46/46;
stale restart 8/8; clean scratch 13/13, direct travel 5/5, gameplay 117/117,
real trade 9/9, simultaneous recall 24/24 and task races 19/19. The first race
setup was refused while the brawler was still logging out from the busy case
and passed on rerun.

Not proven: a delete arriving while a real world save is promoting the same
dirty row (the interleave was forced in the probe and the native test, not met
in live traffic), the SWGRealms API branch, separate server processes and
network loss. No live change, deploy or push.
