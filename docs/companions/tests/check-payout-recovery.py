"""Validate the payout-proof.tsv trace from the controlled recovery drill."""
import argparse
from collections import defaultdict, namedtuple
from pathlib import Path


Row = namedtuple("Row", "pid name oid leader phase fields task start end combat unarmed trust stacks report action")
MEDIC = "Testcodexcare"
HUNTER = "Testcodexbrawl"


def check(ok, message):
    if not ok:
        raise ValueError(message)


def balances(row):
    return (int(row.combat), int(row.unarmed), int(row.trust or 0))


def inventory(row):
    return sorted(stack for stack in row.stacks.split(",") if stack)


def audit(path):
    runs = defaultdict(list)
    identities = {}
    entries = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        row = Row(*line.split("\t"))
        check(row.name in (MEDIC, HUNTER), "Unexpected companion")
        key = row.oid, row.leader
        check(row.leader and identities.setdefault(row.name, key) == key, "Character or owner changed")
        runs[row.pid].append(row)
        if row.phase == "entry":
            task = row.task, row.start, row.end
            check(entries.setdefault(row.name, task) == task, "Different assignment replayed")
            check(row.task == ("relay" if row.name == MEDIC else "hunt") and int(row.end) > int(row.start)
                  and row.fields == "5", "Incomplete or wrong pending task")
            check(balances(row) == (0, 0, 0) and not row.stacks and not row.report,
                  f"Partial payout carried into replay for {row.name} pid={row.pid}")
        else:
            check(row.fields == "0" and not (row.task or row.start or row.end), "Task keys still populated")

    check(len(identities) == 2 and identities[MEDIC][1] == identities[HUNTER][1]
          and identities[MEDIC][0] != identities[HUNTER][0], "Expected distinct companions with one leader")
    batches = list(runs.values())
    check(len(batches) == 6, "Expected four interrupted processes, recovery, then a clean restart")
    expected = [(MEDIC, "cleared"), (MEDIC, "xp"), (HUNTER, "resource"), (HUNTER, "reported")]
    for rows, (name, phase) in zip(batches, expected):
        check([r for r in rows if r.action == "cut"] == [rows[-1]]
              and (rows[-1].name, rows[-1].phase) == (name, phase), "Unexpected cut")
        check(rows[0].phase == "entry" and rows[0].name == MEDIC, "Missing initial replay")
    check(balances(batches[0][-1]) == (0, 0, 0), "Pre-XP cut came too late")
    check(balances(batches[1][-1]) == (286, 0, 0), "Expected XP before trust")
    first = batches[2][-1]
    check(balances(first) == (47, 470, 0) and len(inventory(first)) == 1
          and inventory(first)[0].endswith(":17"), "Expected one resource stack before trust")
    check(all(r.action == "observe" for rows in batches[-2:] for r in rows), "Recovery was interrupted")
    check(all(r.phase == "dashboard" for r in batches[-1]), "Paid task replayed after a clean save")

    def single(rows, name, phase):
        found = [r for r in rows if r.name == name and r.phase == phase]
        check(len(found) == 1, f"Expected one {phase} for {name} in process {rows[0].pid}")
        return found[0]

    for name in (MEDIC, HUNTER):
        for rows in batches[2:5]:
            single(rows, name, "entry")
        settled = single(batches[4], name, "reported")
        wanted = (286, 0, 2) if name == MEDIC else (47, 470, 1)
        check(balances(settled) == wanted and settled.report.endswith(f"Trust +{wanted[-1]}."),
              f"Wrong payout for {name}")
        for rows in batches[4:]:
            current = single(rows, name, "dashboard")
            check(balances(current) == wanted and current.report == settled.report
                  and inventory(current) == inventory(settled), f"Stored reward changed for {name}")
        prior = single(batches[3], name, "reported")
        check(balances(prior) == wanted and prior.report == settled.report, f"Replay changed {name} report")
        if name == MEDIC:
            check(not inventory(settled), "Unexpected patrol items")
        else:
            stacks = [stack.split(":") for stack in inventory(settled)]
            check(len(stacks) == 3 and len({s[0] for s in stacks}) == 3 and len({s[1] for s in stacks}) == 3
                  and all(qty == "17" and f"17 {resource} (" in settled.report for _, resource, qty in stacks),
                  "Hunt report and resource stacks disagree")
        print(f"{name} combat XP, unarmed XP, trust {wanted}, resource stacks {len(inventory(settled))}")
    print("PASS  Four interrupted processes, one completed recovery, no replay after clean restart")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    try:
        audit(parser.parse_args().trace)
    except ValueError as error:
        parser.error(str(error))
