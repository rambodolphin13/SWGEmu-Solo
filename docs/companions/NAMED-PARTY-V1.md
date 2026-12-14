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
can recall the party again. If the group fills after a summon, the companion stays out
and the owner receives a message when the membership check finds it ungrouped.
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
  the matching timer before taking the travel snapshot. The roster query runs outside
  the player lock. The server rechecks the session and device after acquiring locks.
- SWG-019. Each account companion spawn holds a process-local claim on the character
  OID through publication. The caller checks for a previously published stand-in after
  taking the claim. Early exits release the claim, including a failed world transfer.
- SWG-020. The owner, pet and device are locked in that order. Role writes require
  the original session, an active linked pet, and a matching offline character.
- SWG-021. The server decodes and re-encodes a candidate before replacing the saved value.
- SWG-022. One second after the invitation, the server checks the summon token and
  group membership. It only reports a still-active summon. It never evicts a member.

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
