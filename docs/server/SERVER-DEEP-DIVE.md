# Server deep dive (2026-12-07/08, Claude, overnight)

The owner asked for a look at "the bones of the server": how Core3 is built, run and saved, and what would make it
better. This file holds the findings, what was changed, how each change was checked, and what is left for the owner.
Measurements were taken on this PC (24 cores, 31 GB for WSL) with the live server idle (no players) and in a restore
sandbox (`/opt/swgemu-sandbox/perf`, from backup `20261207-231014-before-server-dive`).

## Short version

| # | Finding | Effect | Status |
|---|---|---|---|
| 1 | Skill point budget: on-load check still used stock 250 | after every restart, characters past 250 points could not learn new skills | fixed, tested (see 1) |
| 2 | NPC ships in space think every 2 s forever, even with nobody near | idle server CPU climbs to 12-16 % of a core | fixed, measured (see 2) |
| 3 | Test client wrote DEBUG logs to a file whatever its level | 21 GB of logs in two days | fixed (see 3) |
| 4 | A crash kills the server silently: no restart, no backtrace, no core dump | an overnight crash = server down until morning, no clue why | **installed 2026-12-08** (owner OK), crash-tested |
| 5 | Every Manager "Build" wipes the build folder | 8+ min per C++ deploy instead of ~1 min | **installed 2026-12-08** (owner OK): no-change build 8 s |
| 6 | -O3 + ThinLTO build (the "64-bit client" question) | ~3 % less CPU at startup, same 20 s | measured, not worth it |
| 7 | Smaller items (config, disk, dead knobs) | see 7 | listed, owner's call |


## How the server is put together (what was read)

- **Process**: one `core3` (Clang 19, RelWithDebInfo `-O2 -g`, `-march=native`, jemalloc, 64-bit: it already uses
  ~5 GB) started by the Manager's `start-server.sh` with `nohup`. 82 threads: 12 task workers, one task queue per zone
  (12 ground, 10 space), 4 slow-queue threads, navmesh, DB and network threads.
- **Startup**: ~25 s to READY on live (templates, Lua, zones, navmesh areas, spawns).
- **Saving**: every 5 min (`ObjectManager.updateToDatabaseTime`, engine default 300,000 ms) the object manager pauses
  the task manager, copies changed objects into RAM and commits them to BerkeleyDB in the background, then
  checkpoints. Steady state on live: 88-800 objects per save, a 15-30 ms pause. Only the first save after a start is
  big (80,000 objects, ~0.5 s). Healthy; nothing to change.
- **Databases**: BerkeleyDB 884 MB in `bin/databases` (navareas 280 MB, clientobjects 42 MB, strings 39 MB, the rest
  small) + MariaDB 166 MB (accounts, characters, galaxy). Old BDB log files are removed automatically.
- **Engine settings file**: engine keys (save interval, BerkeleyDB cache, task threads) are read from
  `bin/conf/core3engine.lua`, which does not exist here, so every engine default is in effect. `config.lua` is not
  read for them.
- **SIGTERM** already does a clean save-and-exit (goal 10, live since 2026-12-06).

## 1. Skill points: the solo budget was lost on every restart (fixed)

- The rebalance raised the budget to 11,250 (`player_creation_manager.lua`, and two hard-coded 11250s in
  `SkillManager.cpp`), but `CreatureObjectImplementation::notifyLoadFromDatabase` still recounted against **250**.
  Every load from the database (the first login after a restart) set "points left" to 250 minus points spent:
  negative for anyone past 250. The live log shows it ("on load mismatch calculated: 205 found: 11205").
- Effect: after a restart, such a character could not learn **any** new skill (trainer or `/grantSkill`) until some
  other skill change happened to recount the points. Known as "bugs or unclear" #1 in
  `docs/baseline/SOLO-CHANGES.md`, which named only the two SkillManager copies.
- Fix (local commits `a8b2f87f31` then `05ebe819f2`): the on-load copy now says 11250 like the other two. A first
  version read the Lua value through a getter, but the Solo Manager's **Save** (`panel/generate_config.py`) rewrites
  every `totalSkillPointsWasted = <n>` literal in both files from its skill-points setting and fails when it finds
  none, so the literals stay and the Manager keeps all three equal to `player_creation_manager.lua`. A wrong stored
  value heals itself on the next load.
- Test: DevKit `server/skill-points-setup`, restart, `server/skill-points-relog`. On the sandbox: **old binary
  FAIL** (log: "calculated: -218"), **new binary PASS** (log: "on load mismatch calculated: 10782 found: -218",
  i.e. corrected), and after a second restart no mismatch is logged at all. A quick relog does not show the bug: the
  character stays in memory; it takes a load from the database.


## 2. Space NPC ships kept thinking with nobody around (fixed)

- Every NPC ship's AI (`ShipAiAgentImplementation::activateAiBehavior`) rescheduled itself every 2 s forever, plus a
  2,048 m octree sweep (`updateZone`) per ship per tick, even with no player in any space zone. Ground AI stops when
  `numberOfPlayersInRange` is 0; ship AI never did. The space zones fill with ships over the first hour after a
  start, so idle CPU climbed and then stayed at 12-16 % of a core (all of it space zone threads).
- Fix (`ShipAiAgentImplementation.cpp`, Solo-marked): with no player ship in range the tick is 30 s instead of 2 s
  (mission-owned and escort ships keep the normal rate). The first player ship coming in range wakes the ship at once
  (a deferred task, so the zone lock is never taken in the wrong order). A ship mid-leg still finishes its leg:
  movement runs in `ShipObjectTimerTask`, not in the behaviour tick. Despawn timers and spawn counting are separate
  tasks and unchanged.
- Measured in the sandbox, same backup, same uptime, nobody online, 120 s samples (100 % = one core):

  | binary | after 31-33 min | memory |
  |---|---|---|
  | live (before) | **12.9 %** | 4.92 GB |
  | patched | **2.3 %** | 4.86 GB |

- Checked in game on the sandbox: `jtl/npc-attacks` 5/5 (an NPC ship spawned beside us wakes and attacks),
  `jtl/launch-fly-land` 5/5, `jtl/escape-pod` 5/5, CorSec patrol 21/22. `jtl/dogfight` failed (our shots missed)
  **the same way on the old binary** (twice), as did CorSec's "shot down by our guns" step: a sandbox tester issue,
  not this change. On the live server these pass (see deploy below).
- Second version (01:50): after the first live deploy, `companion/wingman` failed twice at "pilot's ship is in
  space" (the client never saw the wingman). The slow tick now never applies to a ship's first schedule (a new spawn
  or a just-woken ship gets its in-range scan at the normal rate) or to ships following another ship (wingmen).
  Sandbox: the new rule found the wingman 5/5; the old live binary also missed it 1 in 3 in the sandbox, so the test
  is flaky there anyway, but the stricter rule costs nothing. Commit 1b39df3b68.

## Deploy and incident (2026-12-08)

- Live backups first: `20261207-231014-before-server-dive`, `20261208-004836-pre-server-dive-deploy`,
  `20261208-010722-after-server-dive-deploy`, `20261208-020209-before-ship-ai-v2` (all 31/31).
- 01:05 live with fixes 1-3, 02:05 with the second ship-AI version. Live checks as Testkit: smoke 2/2,
  `jtl/launch-fly-land` 5/5, `jtl/escape-pod` 5/5, `jtl/dogfight` 7/7, `jtl/corsec-patrol-1` 22/22; results after the
  second deploy are in `OVERNIGHT-NOTES.md`.
- **Incident, my fault:** at 00:04:54 I ran `swg test unit`, which ran `core3 runUnitTests` inside the live `bin/`.
  It opened the live BerkeleyDB environment with recovery while the server was running; the server logged
  `BDB0060 PANIC` at 00:04:56 and could not save after that (its stop hung and was killed at 55 s). Last good save
  00:02:57, nobody online, so nothing was lost. After the restart, recovery was clean (READY, no DB errors) and the
  backup after it verified 31/31. Fix: DevKit `swg test unit` now runs in a scratch copy of `bin/` with empty
  databases (DevKit commit 1fc66c9); rerun with live up: 260 pass / 2 known fails, no PANIC, next live save fine.

## 3. Test client logs: 21 GB in two days (fixed)

- `bin/log/zArchive` on the live server held **212 `core3client-*.log` files, 21 GB**, written 2026-12-05..07 (about
  10 GB a day of testing). Each DevKit test run wrote ~100 MB: `[ZoneClient] DEBUG - PROCESSING`, `[DatabaseManager]
  DEBUG - commiting local transaction` and so on, one line per packet.
- Cause: `ClientCore` opens a global file logger (`log/core3client.log`) whose level is engine3's default, **DEBUG**,
  whatever `--log-level` says (the DevKit passes `warning`; that only sets the console level). Nothing reads the file;
  the DevKit keeps each run's console output in `DevKit/state/tests/<run>/client.log`.
- Fix (local commit `75ce697750`): the file logs at INFO, or lower if `--log-level` asks for less.
- Not done (deleting files is the owner's call): the 21 GB already there can go with
  `rm /opt/swgemu-solo/source/MMOCoreORB/bin/log/zArchive/core3client-*.log` (as root in WSL).

## 4. Crash resilience: a crash today is silent and final (installed 2026-12-08)

What happens today when core3 crashes (from the engine3 source and the live setup):
- No handler prints a backtrace (engine3's SIGSEGV translator is commented out), `ulimit -c` is 0 so no core dump,
  and nothing restarts the server. The log just stops; DevKit's `swg server status` reports `crashed` later.
- Progress since the last save (up to 5 min) is lost; BerkeleyDB recovers to the last committed save on the next start.
- Core3's own `./core3 service` watchdog is not usable: its deadlock check and crash handler are TODO stubs, it
  restarts forever with no back-off, and it bypasses the SIGTERM clean-save path. `StatusServer`'s "lock-up check"
  (`StatusInterval`) never detects anything; the config comment is misleading.

Proposed (files in `SWGSPProject/wsl/proposed/`, nothing installed):
- `run-core3.sh`: runs core3; on a crash keeps the console log in `logs/runs/<start>-crashed/` (the layout `swg server
  runs` already reads) with `backtrace.txt` (gdb, every thread, from the core dump; the multi-GB dump is then
  deleted), and starts core3 again after 10 s. Gives up after 3 crashes in 15 min (logged in `logs/crashes.txt`),
  leaving `core3.pid` behind so `swg server status` still flags the crash. `runtime/core3.pid` always holds the real
  core3 pid, so the stop script, the panel and the DevKit work as before.
- `start-server.sh`: starts `run-core3.sh` (with `setsid`) instead of core3, and refuses a second start while the
  wrapper is between restarts.
- `stop-server.sh`: one added line, `touch runtime/stop-requested`, before SIGTERM, so a planned stop (and the KILL
  fallback after 55 s) is never mistaken for a crash.
- Tested offline 2026-12-07 23:41 with a stand-in core3 (a small C program that segfaults on cue) through
  `systemd-run`, as the DevKit starts the server: crash -> run kept with `exit_status 139`, `reached_ready`, a gdb
  backtrace pointing at the crashing line, core dump removed, new core3 started; planned stop -> clean exit, pid files
  removed, no restart; three quick crashes -> gave up, `core3.pid` left. Not yet tried with the real core3 (the SIGTERM
  save path is unchanged: the stop script still signals core3 itself).
- To install: copy the three files to `D:\SWGSPProject\wsl\` (`run-core3.sh` also to `/opt/swgemu-solo/`, `chmod +x`),
  then stop/start the server once. Note `bin/` will briefly hold a core dump after a crash (several GB) until gdb
  has read it.

## 5. Build time: every Manager build is a full rebuild (installed 2026-12-08)

- `build-server.sh` starts with `rm -rf build/unix`, and ccache is enabled in CMake but not installed. So every C++
  deploy compiles all 1,541 files. Measured here: **full build 8.3 min** (ninja -j22), **the same tree after 5 changed
  files: 37 s**. The Manager's make build is a little slower than ninja.
- Proposed `SWGSPProject/wsl/proposed/build-server.sh`: same compiler, flags and build type, but keeps the build
  folder (incremental); `CLEAN=1` gives the old full rebuild. Optional on top: `apt install ccache` (CMake already
  looks for it), which also makes a `CLEAN=1` rebuild fast.


## 6. A faster build, like the 64-bit client? (measured: ~3 %)

- The server is already 64-bit (ELF x86-64, ~5 GB in use). It is already built with Clang 19, `-O2`,
  `-march=native` and jemalloc.
- Tried: `-O3` + ThinLTO (lld, llvm-ar, `-g1`), built in `/opt/swgemu-build/perf/MMOCoreORB/build-lto` (13 min).
  Three alternating starts of each in the sandbox: both reach READY in ~20 s; CPU used to get there **37.4 s vs 38.7 s
  (-3 %)**. The binary is 132 MB instead of 382 MB (mostly the thinner debug info).
- Verdict: not worth it. The client gained a lot because it was CPU-bound drawing frames; this server is idle >97 %
  of the time on 24 cores, and its waste was work it should not have been doing at all (section 2), not slow code.
  LTO would also slow every build and thin out crash backtraces. If the player bots (goal 3) ever load the server
  for real, profile first (PGO is possible: `llvm-profdata-19` is installed).


## 7. Smaller findings (owner's call; nothing changed)

- **`DumpObjFiles`** defaults to on when missing from `config.lua`: every navmesh build also writes a text `.obj` for
  RecastDemo. `bin/navmeshes/` holds 108 of them, 1.3 GB, from the first build on 2026-12-05; nothing reads them (the
  meshes live in `navareas.db`). Suggest `DumpObjFiles = 0` in `config.lua` and deleting `bin/navmeshes/*.obj`. The
  DevKit's sandbox restore now skips them (DevKit commit `3797935`).
- **Companion task timing is still at test speed on live**: `bin/conf/config-local.lua` (Manager-generated) has
  `Core3.AccountCompanions = { Enabled = true, TaskTimeScale = 0.01 }` with the comment "test timing: tasks finish
  ~100x faster". Intended for play? (question in OVERNIGHT-NOTES).
- **Unit tests** (`swg test unit`, live binary): 260 pass, 2 fail, both hygiene, not bugs:
  `ConfigManagerTest.TreFiles` expects the stock patch TRE first (solo mods are first on purpose), and
  `LuaMobileTemplatesTest` flags the 11 solo vendors (objectName not in the name table, no `mobType`, damage 0), the
  dancer/musician buffers, the doctor droid and the 30 Living World residents `lw_res_mo01-30` (no `mobType`). Fixing
  the templates (`mobType = MOB_NPC`, damage 1) or teaching the test about solo NPCs would make the suite a clean
  deploy gate.
- **Dead or misleading knobs**: `ZoneProcessingThreads` in `config.lua` is read by nothing (zone threads come from
  `Core3.Zone.Threads*`, default 1 per zone). `StatusInterval`'s "check if zone is locked up" never detects anything.
- **Engine defaults**: `bin/conf/core3engine.lua` does not exist, so save interval (5 min), BerkeleyDB cache (250 MB)
  and log buffer (250 MB), and task threads (12 workers) are engine defaults. All fine at this size; the file is the
  place to change them (e.g. a shorter save interval once the crash wrapper exists: a save is a 15-30 ms pause).
- **Memory** (~5 GB) is mostly object templates, one Lua state per worker thread with every screenplay loaded,
  navmeshes and the BerkeleyDB cache. 31 GB is available, so nothing to do; jemalloc arena tuning
  (`MALLOC_CONF=narenas:8`) could save a few hundred MB if it ever matters.
- **Disk**: backups 17 GB in `/opt/swgemu-backups` (35, manual ones are never pruned), plus the 21 GB of test client
  logs (section 3) and 1.3 GB of `.obj` (above). 888 GB free.
- **Log noise**: ~110 startup warnings are stock (missing `ship_chassis_*` datatables, client `.cdf` files);
  "unknown appearance type SPRT" is one sprite appearance Core3 does not model; "Invalid enqueueCommand actionCRC=0"
  lines come from the test client.

## Left for the owner

Installed 2026-12-08 06:04 with the owner's OK: crash wrapper, incremental build script (same make target and flags as
before, the build folder is no longer wiped; `CLEAN=1` for a full rebuild), `DumpObjFiles = 0` and the 22 GB cleanup.
Checks: restart under the wrapper + smoke 2/2; a real SIGSEGV on a sandbox copy restarted in 18 s with a backtrace in
`logs/runs/<start>-crashed/`, and a planned stop after it ended cleanly. Old scripts: `D:\SWGSPProject\wsl\*.bak-20261208`.

Still open:
1. Companion `TaskTimeScale = 0.01` on live: keep or remove?
2. Unit-test hygiene (section 7): fix the solo NPC templates, or mark them as known in the test.
