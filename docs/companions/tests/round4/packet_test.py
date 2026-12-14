"""SWG-035 integration on a disposable sandbox: real login packets, BerkeleyDB purge, same-name recreation.

The client root's bin needs a log folder. Needs a clean (probe-free) Core3 running in the sandbox, a core3client built with packet_client.py
(--client-root, its MMOCoreORB folder), scene_key.c compiled in WSL (--scene-key), DevKit on PYTHONPATH
and SWG_ACTOR set. Set Core3.PurgeDeletedCharacters = 1 and a 60 s world save (bin/engine3.lua:
ObjectManager = { updateToDatabaseTime = 60000 }) in the sandbox first, so the purge finishes in minutes.
The tester's account gets one alt, Test<as>reuse, which is deleted through the login server and made again.

1. Real character creation (g2-packet-alt.json), saved, stop: the creature is in sceneobjects.db.
2. Delete packet before account login: refused, rows unchanged.
3. Logged in, delete packet for --foreign-oid (another account's character): refused, its rows unchanged.
4. Logged in, delete packet for the alt: success, deletion record, no saved or dirty row.
5. Next login no longer lists the alt. A repeated packet for it resolves to success from the record.
6. Purge task marks the record db_deleted = 1. Stop: the old creature is gone from sceneobjects.db.
7. Same name made again (new ID), it logs in, survives a restart, and the old record stays excluded.
"""
import argparse
import os
import re
import subprocess
import time
from pathlib import Path
from swgkit import backup, serverctl, tester

p = argparse.ArgumentParser()
p.add_argument("--as", dest="who", required=True)
p.add_argument("--sandbox", required=True)
p.add_argument("--client-root", required=True)
p.add_argument("--scene-key", required=True)
p.add_argument("--foreign-oid", type=int, required=True)
p.add_argument("--existing", action="store_true", help="the alt was made by an earlier, interrupted run")
a = p.parse_args()
port = backup.sandbox_login_port(a.sandbox)
if not os.getenv("SWG_ACTOR") or port == 44453 or not re.fullmatch(r"[a-z0-9-]+", a.sandbox):
    p.error("Set SWG_ACTOR and use a disposable sandbox")

here = Path(__file__).resolve().parent
t = tester.testers()[a.who]
name = tester.alt_name(a.who, "reuse")
failures = []


def check(label, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + label + (f": {detail}" if detail else ""), flush=True)
    if not ok:
        failures.append(label)
    return ok


def sql(q):
    return tester._sql(q, a.sandbox)


def rows(oid):
    """dirty/saved/record and db_deleted (or -)."""
    counts = [sql(f"SELECT COUNT(*) FROM {x} WHERE character_oid={oid}")
              for x in ("characters_dirty", "characters", "deleted_characters")]
    flag = sql(f"SELECT db_deleted FROM deleted_characters WHERE character_oid={oid}") or "-"
    return "/".join(counts) + " " + flag


def alt_oid():
    got = sql(f"SELECT character_oid FROM characters WHERE firstname='{name}' AND account_id={t['account_id']} "
              f"UNION SELECT character_oid FROM characters_dirty WHERE firstname='{name}' AND account_id={t['account_id']}")
    return [int(x) for x in got.split()]


def scenario():
    with tester.on_target(a.sandbox):
        report = tester.run(str(here / "g2-packet-alt.json"), a.who)
    return report["ok"], report.get("run") or report.get("dir") or ""


def stop():
    backup.sandbox("stop", a.sandbox)


def start():
    backup.sandbox("start", a.sandbox)
    backup.wait_ready(a.sandbox, timeout=900)


def scene(oid, present):
    script = (f"cd /opt/swgemu-sandbox/{a.sandbox}/bin/databases && {a.scene_key} {oid} {1 if present else 0}")
    r = serverctl.wsl(["bash", "-c", script], timeout=120)
    return r.returncode == 0, r.stdout.decode(errors="replace").strip()


def packet(mode, oid):
    env = {"G2_PACKET": mode, "G2_OID": str(oid), "G2_GALAXY": str(galaxy), "G2_NAME": name,
           "G2_PORT": str(port), "G2_USER": t["username"]}
    os.environ.update(env)
    forwarded = [x for x in os.environ.get("WSLENV", "").split(":") if x and x.split("/")[0] not in env]
    os.environ["WSLENV"] = ":".join(forwarded + [k + "/u" for k in env])
    run_dir = tester.run_folder(f"g2-packet-{mode}-{a.who}")
    with tester.on_target(a.sandbox, a.client_root), tester.session(a.who):
        c = tester.Client({**tester._base_options(t), "actions": []}, run_dir)
        try:
            code = c.wait(90)
        finally:
            c.close()
    log = (run_dir / "client.log").read_text(errors="replace")
    replies = re.findall(r"G2_PACKET reply=(\d+)", log)
    listed = re.findall(r"G2_PACKET listed (\S+) (\d+)", log)
    print(f"  {mode} {oid}: exit {code}, replies {replies}, listed {len(listed)} ({run_dir.name})", flush=True)
    return code, replies, listed


def wait_for(fn, timeout, every=10):
    end = time.time() + timeout
    while time.time() < end:
        if fn():
            return True
        time.sleep(every)
    return fn()


# 1. Real creation, saved to characters and BerkeleyDB
if a.existing:
    print(f"Using the {name} made by an earlier run", flush=True)
elif alt_oid():
    p.error(f"{name} already exists in this sandbox; use a fresh restore or --existing")
else:
    ok, run = scenario()
    check("alt created through the login and zone servers", ok, run)
oids = alt_oid()
if not check("one new character row", len(oids) == 1, str(oids)):
    raise SystemExit(1)
old = oids[0]
galaxy = int(sql(f"SELECT galaxy_id FROM characters_dirty WHERE character_oid={old} UNION "
                 f"SELECT galaxy_id FROM characters WHERE character_oid={old}").split()[0])
check("saved by the world save", wait_for(lambda: rows(old).startswith("0/1/0"), 400), rows(old))
foreign_before = rows(a.foreign_oid)
stop()
check("creature present in sceneobjects.db", *scene(old, True))
start()

# 2. No account on the session
code, replies, _ = packet("anonymous", old)
check("delete before login refused", code == 81 and replies == ["1"], f"exit {code} {replies}")
check("rows unchanged after refused anonymous delete", rows(old) == "0/1/0 -", rows(old))

# 3. Another account's character
code, replies, listed = packet("foreign", a.foreign_oid)
check("delete of another account's character refused", code == 81 and replies == ["1"], f"exit {code} {replies}")
check("its rows unchanged", rows(a.foreign_oid) == foreign_before, rows(a.foreign_oid))

# 4. Own character
code, replies, listed = packet("own", old)
check("listed before delete", [n for n, o in listed if int(o) == old] == [name], str(listed))
check("own delete acknowledged", code == 80 and replies == ["0"], f"exit {code} {replies}")
check("deletion record, no saved or dirty row", rows(old) == "0/0/1 0", rows(old))

# 5. Hidden from the next list; a repeated packet resolves from the record
code, replies, listed = packet("own", old)
check("next login no longer lists it", code == 92 and all(int(o) != old for _, o in listed), f"exit {code}")
code, replies, _ = packet("foreign", old)
check("repeated delete answered success from the record", code == 80 and replies == ["0"], f"exit {code} {replies}")
check("still exactly one record", rows(old) == "0/0/1 0", rows(old))

# 6. Purge
check("purge marks the record", wait_for(lambda: rows(old).endswith(" 1"), 900, 15), rows(old))
stop()
check("old creature removed from sceneobjects.db", *scene(old, False))
start()

# 7. Same name again
ok, run = scenario()
check("same name created again", ok, run)
oids = alt_oid()
check("new character ID", len(oids) == 1 and oids[0] != old, str(oids))
new = oids[0] if oids else 0
check("new one saved", wait_for(lambda: rows(new).startswith("0/1/0"), 400), rows(new))
stop()
check("new creature in sceneobjects.db", *scene(new, True))
check("old creature still absent", *scene(old, False))
start()
ok, run = scenario()
check("recreated character logs in after restart", ok, run)
check("old record kept and only the new name row", rows(old) == "0/0/1 1" and alt_oid() == [new],
      f"{rows(old)} {alt_oid()}")
print(f"{len(failures)} failure(s)" + (": " + "; ".join(failures) if failures else ""))
raise SystemExit(1 if failures else 0)
