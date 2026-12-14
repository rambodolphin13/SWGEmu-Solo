"""SWG-035 connection reuse probe against a disposable slot 7 restore.

Needs a red/green build from instrument.py, the tester Testcodex (the probe
only answers that character) and DevKit on PYTHONPATH. Seeds a dirty-only
character (77777777777200) and a saved one (77777777777201), runs g2-reuse.json
and checks the rows. Fixed build: dirty-only refused and kept (1/0/0), saved
deleted with a deletion record (0/0/1). The build at 1a2bdd4e9a answers
"reuse 0 0" and "reuse 1 -1" and leaves 0/0/0 and 0/1/1.
"""
import argparse
import os
from pathlib import Path
from swgkit import backup, tester

parser = argparse.ArgumentParser()
parser.add_argument("--as", dest="tester", required=True, choices=["codex"])
parser.add_argument("--sandbox", required=True, choices=["codex-g2fix5", "claude-g2fix5"])
args = parser.parse_args()
if os.getenv("SWG_ACTOR") not in ("codex", "claude") or backup.sandbox_login_port(args.sandbox) != 46153:
    parser.error("Set SWG_ACTOR and use a disposable slot 7 sandbox")


def sql(statement):
    return tester._sql(statement, args.sandbox)


tables = ("characters_dirty", "characters", "deleted_characters")
ids = (77777777777200, 77777777777201)
where = f"character_oid IN {ids}"
for table in tables:
    if sql(f"SELECT 1 FROM {table} WHERE {where}"):
        raise RuntimeError("Fixture collision")
try:
    for i, oid in enumerate(ids):
        sql(f"INSERT INTO {tables[i]} SELECT {oid},9012345,galaxy_id,'Gtworeuse{'ab'[i]}',"
            "'',race,gender,template,creation_date FROM characters LIMIT 1")
    with tester.on_target(args.sandbox):
        report = tester.run(str(Path(__file__).with_name("g2-reuse.json").resolve()), args.tester, echo=print)
    rows = [[sql(f"SELECT COUNT(*) FROM {table} WHERE character_oid={oid}")
             for table in tables] for oid in ids]
    print("dirty/saved/tombstone", rows)
    if rows != [["1", "0", "0"], ["0", "0", "1"]] or not report["ok"]:
        raise AssertionError("connection reuse regression")
    print("PASS connection reuse")
finally:
    for table in tables:
        sql(f"DELETE FROM {table} WHERE {where} AND account_id=9012345")
