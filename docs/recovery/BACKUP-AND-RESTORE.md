# Backup and restore (goal 10, first milestone)

Status: **built and tested in a sandbox** (2026-12-06). The tools are `swg backup ...` in the DevKit (`DevKit/swgkit/backup.py`,
`backup_wsl.py`). Nothing here stops, restarts or writes to the live server.

## What a backup is

Core3 keeps its world in two places, and they only work as a pair:

- **MariaDB** (`swgemu` database): accounts, character names, galaxy row, missions and so on.
- **BerkeleyDB** (`bin/databases/`): every object, including characters, inventories, credits (`credits.db`) and
  structures.

If you restore one without the other, characters show up on the select screen but cannot enter the world. Never copy
live `.db` files with `cp`: that corrupts characters. Core3's console "backup" is only a forced save, not a copy.

`swg backup create` uses the recipe Infinity and other servers use (Reference Library, digest README section 10):

1. `mysqldump --single-transaction` of `swgemu`, one consistent snapshot.
2. `db5.3_hotbackup` of `bin/databases` straight after. It copies the database files and logs, then runs recovery on
   the copy. It runs without `-c`, so it does not checkpoint the live environment or remove its logs.
3. A copy of `bin/conf`, then a `manifest.json` with checksums, the character list, the core3 build time and the last
   save. Finally `db5.3_verify` runs on every file.

Backups go to `/opt/swgemu-backups/<id>/` in WSL. That folder is root-only because `conf/` holds the database password.
The first backup took about 1 second and was 490 MB, with `navareas.db` included.

**What a backup holds.** BerkeleyDB holds the world as of the last finished save. Saves run about every 5 minutes; the
manifest's `last_save` shows when the last one ran. MariaDB holds the world as of the dump. A character created after
the last save is in MariaDB (`characters_dirty`) but has no objects yet. The manifest counts these rows. If the count is
not 0, wait for the next save and take the backup again.

## Commands

```
swg backup create [--label name] [--skip-navareas]   while the server runs
swg backup list
swg backup verify <id|latest>                        checksums + db_verify again
swg backup restore <id|latest> [--name restore] [--replace]
swg backup sandbox start|stop|status|remove [name] [--wait]
swg backup probe <live|sandbox-name> [--as tester]   log a tester in: /snoop export + /snoop credits
swg backup compare <probe-a.json> <probe-b.json>
swg backup offsite [<id|latest>] [--list]            copy to D:\SWGBackups (another SSD) and check every checksum
swg backup prune [local|offsite|both] [--keep N]      delete the oldest 'auto' backups; manual ones are never touched
swg backup auto                                       create + offsite + prune; one JSON line in state/backups/auto.log
swg backup schedule install|remove|status [--hours 6]  Windows scheduled task that runs `auto`
```

### Automatic backups and copies off the WSL disk (live since 2026-12-06)

The WSL disk (`ext4.vhdx`) is on C: (Samsung 970 EVO Plus, disk 2). D: is a different SSD (disk 1), so copies go to
`D:\SWGBackups` (`/mnt/d/SWGBackups`; setting `backup_offsite_root`). A copy is written as `<id>.partial`, every file is
checked against the manifest's sha256, and only then is it renamed. A full `verify` (db_verify) of a D: copy passed
31/31.

The scheduled task **SWGEmu Solo backup** runs `pythonw -m swgkit backup auto` from `DevKit` every 6 hours while the
owner is logged on (first run 21:00 on 2026-12-06), with no window. Each run backs up the live server (skipped when
Core3 is not running), copies it to D: and prunes: it keeps the newest 8 automatic backups in WSL (about 4 GB) and 30
on D: (about 15 GB, a week at 6-hour spacing). Settings: `backup_keep_local`, `backup_keep_offsite`. Prune only deletes
backups labelled exactly `auto`; manual backups stay until you delete them. History shows these runs as `by schedule`.

To restore from a D: copy, copy its folder back into `/opt/swgemu-backups/` and use `swg backup restore <id>` as usual.

`--skip-navareas` leaves out `navareas.db` (280 MB). Core3 rebuilds it, but the first start then uses a lot of CPU for
10 to 15 minutes.

## Restore: always into a sandbox first

`swg backup restore` builds `/opt/swgemu-sandbox/<name>/`. It refuses any path inside the live root `/opt/swgemu-solo`.
The sandbox gets:

- a copy of the backup's databases, with `db5.3_recover` run on it. The backup itself is never changed.
- its own MariaDB server (`mariadbd` on port 3399, data in `<sandbox>/mysql`), loaded from the dump. Its galaxy row
  points at the sandbox ports.
- copies of `core3`, `scripts/`, `custom_scripts/`, `terrain/` and `navmeshes/`, because Core3 writes into some of
  these. It also gets the backup's `conf/`, with sandbox overrides appended to `config-local.lua`. Only the TRE folder
  is linked, because Core3 only reads it.
- its own ports: login 45453, zone 45463, ping 45462, status 45455, ORB 45419 and web 45460. The live server keeps
  44453, 44463 and the rest, so both can run at once. Only one sandbox can run at a time.

Core3 and MariaDB run as systemd units `swgsb-<name>-core` and `swgsb-<name>-db`. A sandbox uses about 3.7 GB of disk
and a few GB of RAM while it runs. Stop it when you are done (`swg backup sandbox stop`), and remove it with
`swg backup sandbox remove`.

## Checking a restore

`swg backup probe <target> --as <tester>` logs a DevKit tester into that server and reads the character two ways:

- `/snoop export` makes the server write the character and everything it contains as JSON.
- `/snoop credits` reads cash and bank. Credits live in a separate `CreditObject` that the export leaves out.

Each probe is saved in `DevKit/state/backups/probes/`. `swg backup compare` passes only when both probes have the same
cash and bank, the same skills, and the same contained objects (same oid, class and template).

### Test result, 2026-12-06

The backup `20261206-183215-first-milestone` was taken while the live server ran, with 9 characters and 0 dirty. It
was restored into sandbox `restore`, which reached READY in 18 seconds. The tester character Testclaude
(281474994758596) was used for the check.

| Step | Cash | Bank | Objects | Result |
|---|---|---|---|---|
| After restore | 10,200 | 100,000 | 27: inventory, datapad, equipped items, 23 skills | logs in on Tatooine |
| Added 4,321 cash, waited for the sandbox save, restarted the sandbox | 14,521 | 100,000 | 27, all the same oids, classes and templates | **pass**: only the intended change |
| Added 100 cash, stopped about 1 minute later **without** a save, started again | 14,521 | 100,000 | 27 | the +100 is **lost** |

The last row matters for goal 10. The live Core3 does not save on SIGTERM, which is what the Solo Manager's
`stop-server.sh` sends (followed by KILL after 30 seconds). So a stop loses up to one save interval (about 5 minutes)
of progress. The fix is in the next section. Until it is live, wait after the last change for a
`master transaction commited` line in the log, then stop.

## Save on a planned stop (live since 2026-12-06 20:18)

**The change.** Core3 now treats SIGTERM (systemd, `stop-server.sh`) and SIGINT (Ctrl-C) as a request to stop cleanly.
It takes the same path as the console `exit` command: disconnect players, run a full save (`createBackup(SAVE_FULL)`),
wait for it to finish, then close. The code:

- `main.cpp` calls `ServerCore::blockStopSignals()` before ServerCore starts any thread, so every thread inherits a
  mask that blocks SIGTERM and SIGINT. No other thread is interrupted by them, for example the console reader's
  `select`, which would be fatal.
- `ServerCore::startStopSignalWatcher()` runs one thread in a `sigtimedwait` loop. On the first signal it logs
  `Received SIGTERM: shutting down with a full save` and queues `exit` on the console pipe. If the console is not open
  yet (the server is still initializing), `handleCommands()` queues `exit` as soon as it opens.
- A second signal exits at once with status 128+signal, without saving: an escape hatch for an operator. BerkeleyDB
  recovers at the next start, but changes since the last finished save are lost.
- The watcher ends when the shutdown finishes, so `pthread_exit` in `main` can return.

The Manager's `stop-server.sh` now waits up to 55 seconds instead of 30 before KILL. The panel gives this script 60
seconds. The source copy is `SWGSPProject/wsl/stop-server.sh`; the installed copy is `D:\SWGSPProject\wsl\`.

**How it was tested (2026-12-06, sandbox `restore` from backup `20261206-183215-first-milestone`).** The test build
was made in `/opt/swgemu-build/sigterm-save`: a copy of the live source with only this change, built with the same
Clang 19 recipe. It was copied over the sandbox's `bin/core3`. The live tree and binary were not touched. In each run,
a helper logged Testclaude into the sandbox, ran `/credits Testclaude add N cash`, and logged out. The stop came at
once, followed by a start and `swg backup probe restore --as claude`.

| Binary | Change | Stop | Cash after restart | Result |
|---|---|---|---|---|
| live build | +777 | `swg backup sandbox stop` (SIGTERM), 1 s | 10,200 | lost (old behaviour) |
| patched | +555 | `swg backup sandbox stop` (SIGTERM), 38 s | 10,755 | **kept** |
| patched | +333 | the new `stop-server.sh` against the sandbox PID, 37 s | 11,088 | **kept** |

Log timeline for the second row: SIGTERM at 85 s, `master transaction commited` and `database backup done` at
97 s, `server closed` at 121 s. systemd reported "Deactivated successfully", not a kill. The full save takes about
12 seconds; the zone teardown after it takes most of the rest. Other checks:

- SIGTERM 6 s into startup: the server finished init, then saved and exited cleanly (52 s in all).
- Two SIGTERMs 3 s apart: the process exited at once with status 143 and the line `Second stop signal`.
- All threads but the watcher show SIGTERM and SIGINT blocked in `/proc/<pid>/task/*/status`.

**To make it live (the owner's call):** run `swg server sync` for the three source files, rebuild core3 and restart.
The stop in that restart still runs the old binary, so it does not save. Wait for a save before that stop. Also copy
`stop-server.sh` to `D:\SWGSPProject\wsl\`. With the old 30-second script, the save still finishes in time, but KILL
lands during the zone teardown. After the restart, check the log for `Received SIGTERM` at the next stop.

Live check (owner OK, 19:12): `swg backup probe live --as claude` and `swg backup compare` against the first sandbox
probe gave **ok**. Cash 10,200, bank 100,000, the skills and all 26 contained objects matched the backup.

## Recovering the live server (not tested yet)

Do this only after the backup has passed in a sandbox. It is the owner's call, because it stops the live server.

1. Stop the server (`swg server stop --yes`). With a Core3 that has the stop handler, this also saves. Keep the current `bin/databases` folder and take a `mysqldump` of the
   current database as well. Don't delete anything.
2. Replace `bin/databases` with the backup's `databases/` and run `db5.3_recover -h bin/databases`. Don't leave the
   old `__db.*` region files or `log.*` files in the folder: they belong to the replaced environment. swg-dbConvert's
   `restore.sh` clears them the same way (`Reference Library/tools/swg-dbConvert`). Its README's Phase 1 covers
   environment cleanup (checkpoint, DB_RECOVER fallback, `lsn_reset`).
3. Load the backup's `swgemu.sql` into a fresh `swgemu` database. Check the galaxy row: it should still point at
   44463/44462.
4. Start the server, wait for READY, then run `swg backup probe live` and compare it with the sandbox probe.

A `swg backup recover-live` command is a follow-up. It should do these steps with the owner's `--yes`, and keep what
it replaces.

## Things to know

- Ambient residents and other spawned NPCs may come back as new objects after a restore. That is expected; compare
  characters and player-owned things, not world spawns.
- Deleting `clientobjects.db` wipes decorations placed in snapshot buildings. Never leave it out of a backup.
- Automatic backups are copied to D: (another SSD). A disk failure on C: no longer loses them all; a loss of the whole
  PC still would (no copy outside this PC yet).
- Schema changes: a backup records the core3 build and source commit. Restore a backup into a sandbox running the
  same build, or check the sandbox log for `ObjectVersionUpdateManager` upgrades first.
