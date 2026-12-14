# G2 round 4 sandbox regressions

These tests use a **disposable Core3 build and database**. Never install either instrumented translation unit on a real server. The probes let Testcodex simulate failures and change synthetic roster rows. No test hook belongs in a release.

## Setup

1. Use a fresh DevKit backup restore named `codex-g2fix4` in slot 7, with `SWG_ACTOR=codex`. The fixture refuses other targets. Use an empty fixture account range. Stop if another session owns this name or slot.
2. Run `python instrument.py <MMOCoreORB/src> <new-output-directory>` from this folder. In a separate sandbox build copy only, replace `src/server/login/LoginPacketHandler.cpp` and `src/server/zone/managers/companion/AccountCompanionManager.cpp` with the two emitted files. Rebuild Core3 and use DevKit's sandbox core3 command to install the binary in the stopped sandbox.
3. Prepare Testcodex and the brawler alt Testcodexbrawl, then restart the sandbox so the alt is offline. Stand in town at 3700 -4800 on Tatooine with the brawler stored. Both characters must have been saved.
4. Run the fixture from this folder with DevKit on PYTHONPATH. Use `python fixture.py --as codex --sandbox codex-g2fix4 PHASE` for each phase below. Run each JSON with `swg test run <absolute-path-to-json> --as codex --sandbox codex-g2fix4`. Require all expects with no skips.

## Cases

* **SWG-035** Run phase `seed`, then `g2-decision.json`. The five replies cover an ordinary delete, failure of the old verification read, blocked dirty cleanup, blocked saved cleanup and retry of an already processed tombstone. The fixed path omits verification after an acknowledged insert. The login adapter extracts the local SQL block at build time. It collects the reply code directly and treats a disconnected session as inconclusive. It does not exercise the network, login session, claim or API path.
* Run phase `names`, restart with the same instrumented binary, then run `g2-names.json`. A saved row whose cleanup still fails must not reserve its name. A different OID using another deleted name must own that name. The other two checks require failure for a mismatched account and a refused insert. Run phase `unblock`, repeat `g2-decision.json`, then run phase `check`. Only the replacement and the refused character may remain. The synthetic rows have no corresponding BerkeleyDB player objects.
* **SWG-039** Run `g2-settlement.json`. The probe starts hunting, forces the settlement authorization guard to fail at recall and after expiry, checks selection refusal, then permits a retry. It requires the pending message, a real report, cleared end time and absence of the old empty-handed response.
* **SWG-036** Run `g2-faction.json` or its stricter variant `g2-contents.json`. Both inject the owner's temporary faction and PvP state on a stored neutral stand-in, request radial Store and call the companion. The stricter case also compares the slotted item's OID across repair. These are synthetic overrides, not an actual change of declaration.

Remove the sandbox and scratch build after collecting the results. The accompanying JSON files do not work on a clean production build. The 46 instrumented checks and the restart tests use separate round-three fixtures.

## Round 5: SWG-035 connection reuse (Claude, 2026-12-14)

The login handler read `getRowsAffected()` after `MySqlDatabase::executeQuery` had released the connection lock, and `ResultSet` asked libmariadb for the connection's *current* count. Any statement another thread ran on the same pooled connection in between replaced it. The fix snapshots `mysql_affected_rows` and `mysql_insert_id` in the `ResultSet` constructor, which runs under that lock (`server/db/ResultSet.h`). Three tests, all red on 1a2bdd4e9a's `ResultSet.h` and green after:

* **reuse.py + g2-reuse.json** (real Core3, probe build). `instrument.py` faults 10 and 11 run one more statement on the same `Database*` between the handler's INSERT and its count read: a 1-row `SELECT 1` after a dirty-only OID (INSERT matched 0 rows), a 0-row SELECT after a saved OID (matched 1). `python reuse.py --as codex --sandbox NAME` seeds both rows, runs the probe as Testcodex and checks dirty/saved/record counts. Fixed: replies `reuse 0 1` and `reuse 1 0`, rows 1/0/0 and 0/0/1. Old: `reuse 0 0` (dirty-only acknowledged) and `reuse 1 -1` (count lost), rows 0/0/0 and 0/1/1.
* **native/run_native.sh** (no Core3). Compiles the real `ResultSet.h` of each revision against libmariadb and a throwaway socket-only MariaDB with the shipped table definitions. Two real threads force the same interleaving, plus an INSERT between another INSERT and its `getLastAffectedRow()`. `bash run_native.sh MMOCoreORB/sql/swgemu.sql red=DIR fixed=DIR`.
* **packet_test.py** (clean Core3, real packets). `packet_client.py` adds a `DeleteCharacterMessage` to a disposable core3client. The test makes Test`<as>`reuse through the kit, then sends deletes before account login, for another account's character, for its own alt and again after deletion, waits for the purge task, checks `sceneobjects.db` with `scene_key.c` on the stopped sandbox, makes the same name again and logs it in after a restart. Needs `Core3.PurgeDeletedCharacters = 1` and `ObjectManager = { updateToDatabaseTime = 60000 }` in the sandbox's `bin/engine3.lua`. The client log lines start with `G2_PACKET`.
