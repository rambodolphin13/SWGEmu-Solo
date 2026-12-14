"""MariaDB fault fixtures for a disposable G2 sandbox only.

Run with DevKit on PYTHONPATH. Use a fresh restore for each revision.
"""
import argparse
import os
from swgkit import backup, tester

parser = argparse.ArgumentParser()
parser.add_argument("--as", dest="actor", required=True, choices=["codex"])
parser.add_argument("--sandbox", required=True, choices=["codex-g2fix4"])
parser.add_argument("phase", choices=["seed", "names", "unblock", "check"])
args = parser.parse_args()
if os.getenv("SWG_ACTOR") != args.actor or backup.sandbox_login_port(args.sandbox) != 46153:
    parser.error("Expected codex and a disposable slot 7 sandbox")


def sql(query):
    return tester._sql(query, args.sandbox)


def fault(tag, table, oid, insert=False):
    event, row = ("INSERT", "NEW") if insert else ("DELETE", "OLD")
    sql(f"DELIMITER //\nCREATE TRIGGER g2_{tag} BEFORE {event} ON {table} "
        f"FOR EACH ROW IF {row}.character_oid={oid} THEN SIGNAL SQLSTATE '45000' "
        f"SET MESSAGE_TEXT='G2 {tag} failure'; END IF//")


def seed(oid, name):
    sql(f"INSERT INTO characters SELECT {oid},9012345,galaxy_id,'{name}',"
        "'',race,gender,template,creation_date FROM characters LIMIT 1")


base = 77777777777000
tables = ("characters_dirty", "characters", "deleted_characters")
if args.phase == "seed":
    for table in tables:
        if sql(f"SELECT 1 FROM {table} WHERE account_id=9012345 OR "
               f"character_oid BETWEEN {base} AND {base + 101} LIMIT 1"):
            raise RuntimeError("Fixture collision. Use a fresh disposable restore.")
    for i, suffix in enumerate("abcde"):
        seed(base + i, "Gtwoqa" + suffix)
    sql("INSERT INTO characters_dirty SELECT * FROM characters WHERE account_id=9012345")
    sql(f"INSERT INTO deleted_characters SELECT *,1 FROM characters WHERE character_oid={base + 4}")
    fault("dirty", "characters_dirty", base + 2)
    fault("saved", "characters", base + 3)
elif args.phase == "names":
    sql("DROP TRIGGER g2_dirty; DROP TRIGGER g2_saved")
    seed(base + 100, "Gtwoqae")
    seed(base + 101, "Gtwoqaf")
    fault("retry", "characters", base + 3)
    fault("move", "deleted_characters", base + 101, insert=True)
elif args.phase == "unblock":
    sql("DROP TRIGGER g2_retry; DROP TRIGGER g2_move")
else:
    for table, expected in zip(tables, [[], [100, 101], list(range(5))]):
        rows = sql(f"SELECT character_oid FROM {table} WHERE account_id=9012345 ORDER BY character_oid")
        actual = [int(row) - base for row in rows.splitlines()]
        if expected != actual:
            raise AssertionError((table, expected, actual))
        print("PASS", table, actual)
