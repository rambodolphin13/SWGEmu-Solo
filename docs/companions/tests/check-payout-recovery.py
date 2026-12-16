"""Check a fresh patrol/hunt drill from the private payout probe's TSV trace."""
import argparse
from collections import defaultdict, namedtuple
from pathlib import Path


Row = namedtuple("Row", "pid name oid leader phase fields task start end combat unarmed trust stacks report action")
MEDIC = "Testcodexcare"
HUNTER = "Testcodexbrawl"
AWARDS = {MEDIC: (286, 0, 2), HUNTER: (47, 470, 1)}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def balances(row):
    return int(row.combat), int(row.unarmed), int(row.trust or 0)


def inventory(row):
    return sorted(stack for stack in row.stacks.split(",") if stack)


def fresh(row):
    return balances(row) == (0, 0, 0) and not row.stacks and not row.report


def settled(row):
    wanted = AWARDS[row.name]
    check(balances(row) == wanted and row.report.endswith(f"Trust +{wanted[-1]}."),
          f"Wrong payout for {row.name} in {row.pid}")
    if row.name == MEDIC:
        check("Relay patrol" in row.report and "286 Combat experience" in row.report and not row.stacks,
              "Unexpected patrol report or items")
    else:
        stacks = [stack.split(":") for stack in inventory(row)]
        check("hunting" in row.report and "470 Unarmed Combat experience" in row.report
              and len(stacks) == 3 and all(len(s) == 3 for s in stacks)
              and len({s[0] for s in stacks}) == len({s[1] for s in stacks}) == 3
              and all(qty == "17" and f"17 {resource} (" in row.report for _, resource, qty in stacks),
              "Hunt report and resource stacks disagree")


def read_trace(path, exceptions):
    rows = [Row(*line.split("\t")) for line in path.read_text(encoding="utf-8").splitlines()]
    # Preparation can log an empty dashboard before the first dispatch.
    while rows and rows[0].phase == "dashboard" and fresh(rows[0]) and rows[0].action == "observe":
        rows.pop(0)
    durable = exceptions or any(r.phase == "planned" for r in rows)
    runs = defaultdict(list)
    identities = {}
    entries = {}
    last_pid = None
    for row in rows:
        check(row.name in AWARDS and row.action in ("throw", "cut", "observe"), "Unexpected trace row")
        key = row.oid, row.leader
        check(row.leader and identities.setdefault(row.name, key) == key, "Character or owner changed")
        check(row.pid == last_pid or row.pid not in runs, "Process rows out of order")
        last_pid = row.pid
        runs[row.pid].append(row)
        check(row.phase in ("entry", "planned", "xp", "resource", "reported", "cleared", "dashboard", "queued"),
              f"Unexpected phase {row.phase}")
        pending = row.phase == "entry" or (durable and row.phase not in ("cleared", "dashboard"))
        if pending or (row.phase == "dashboard" and row.fields != "0"):
            task = row.task, row.start, row.end
            check(entries.setdefault(row.name, task) == task, "Different assignment replayed")
            check(row.task == ("relay" if row.name == MEDIC else "hunt") and int(row.end) > int(row.start)
                  and row.fields == "5", "Incomplete or wrong pending task")
        else:
            check(row.fields == "0" and not (row.task or row.start or row.end), "Task keys still populated")
        if row.phase == "entry" and not exceptions:
            check(fresh(row), f"Partial payout carried into replay for {row.name} pid={row.pid}")
        if row.phase == "reported" or (durable and row.phase == "cleared"):
            settled(row)
    check(len(identities) == 2 and identities[MEDIC][1] == identities[HUNTER][1]
          and identities[MEDIC][0] != identities[HUNTER][0], "Expected distinct companions with one leader")
    return list(runs.values()), durable


def single(rows, name, phase):
    found = [r for r in rows if r.name == name and r.phase == phase]
    check(len(found) == 1, f"Expected one {phase} for {name} in process {rows[0].pid}")
    return found[0]


def check_fault(row):
    if row.phase == "xp":
        check(balances(row) == (286, 0, 0) and not row.report, "Expected XP before trust")
    elif row.phase == "resource":
        check(balances(row) == (47, 470, 0) and len(inventory(row)) == 1
              and inventory(row)[0].endswith(":17"), "Expected one resource stack before trust")


def check_readback(row, paid):
    check(row.fields == "0" and balances(row) == balances(paid) and row.report == paid.report
          and inventory(row) == inventory(paid), f"Stored reward changed for {row.name}")


def audit_crashes(batches, durable, combined=False):
    check(len(batches) == 6, "Expected four interrupted processes, recovery, then a clean restart")
    expected = [(MEDIC, "cleared"), (MEDIC, "xp"), (HUNTER, "resource"), (HUNTER, "reported")]
    for rows, (name, phase) in zip(batches, expected):
        check([r for r in rows if r.action != "observe"] == [rows[-1]]
              and rows[-1].action == "cut" and (rows[-1].name, rows[-1].phase) == (name, phase),
              "Unexpected cut")
        check(rows[0].phase == "entry" and rows[0].name == MEDIC, "Missing initial replay")
        check(all(fresh(r) for r in rows if r.phase == "entry"), "Partial grant survived interrupted process")
        check_fault(rows[-1])
    if not durable:
        check(fresh(batches[0][-1]), "Legacy pre-XP cut came too late")
    if combined:
        audit_exceptions(batches[4:], False)
    else:
        check(all(r.action == "observe" for rows in batches[-2:] for r in rows), "Recovery was interrupted")
    check(all(r.phase == "dashboard" for r in batches[-1]), "Paid task replayed after a clean save")

    for name in AWARDS:
        for rows in batches[2:4 if combined else 5]:
            single(rows, name, "entry")
        paid = single(batches[4], name, "cleared" if combined else "reported")
        if durable:
            check_readback(single(batches[4], name, "cleared"), paid)
            verify_plan(batches[4], name)
        # The exception audit checks every post-cleanup dashboard, including
        # repeat reads in the same process. A read during retry is still busy.
        for rows in batches[5 if combined else 4:]:
            check_readback(single(rows, name, "dashboard"), paid)
        for rows in batches[:4]:
            for report in (r for r in rows if r.phase == "reported" and r.name == name):
                check(report.report == paid.report, f"Replay changed {name} report")
    print("PASS  Four interrupted processes, one completed recovery, no replay after clean restart")


def verify_plan(rows, name, grant=None):
    phases = [r.phase for r in rows if r.name == name]
    for index, phase in enumerate(phases):
        if phase == "entry":
            check(phases[index + 1:index + 2] == ["planned"], f"Missing plan on retry for {name}")
    if grant is None:
        grant = "xp" if name == MEDIC else "resource"
    check("planned" in phases and grant in phases and "entry" in phases
          and phases.index("entry") < phases.index("planned") < phases.index(grant),
          f"Missing pending plan before {name} grant")


def check_saved_retry(batches, name):
    """Prove the save contains the partial grant, not an earlier clean assignment."""
    before, after = ([r for r in batch if r.name == name] for batch in batches[:2])
    grant = ["xp"] if name == MEDIC else ["xp", "xp", "resource"]
    check([r.phase for r in before] == ["entry", "planned", *grant, "queued"],
          f"Missing queued retry or unexpected work before shutdown for {name}")
    failed, queued = before[-2:]
    check(failed.action == "throw" and queued.action == "observe", f"Wrong retry boundary for {name}")
    # No XP callbacks on recovery, and only the two outstanding hunt stacks.
    remaining = [] if name == MEDIC else ["resource", "resource"]
    check([r.phase for r in after] == ["entry", "planned", *remaining, "reported", "cleared", "dashboard"],
          f"Unexpected settlement after restart for {name}")
    for row in (queued, after[0], after[1]):
        check(balances(row) == balances(failed) and inventory(row) == inventory(failed)
              and row.report == failed.report, f"Partial grant lost or changed at shutdown for {name}")


def audit_exceptions(batches, saved):
    check(len(batches) in ((2, 3) if saved else (1, 2)), "Unexpected process count for exception drill")
    attempts = [row for batch in batches[:2 if saved else 1] for row in batch]
    check(all(row.action != "cut" for row in attempts), "Unexpected crash")
    if len(batches) > (2 if saved else 1):
        check(all(r.phase == "dashboard" and r.action == "observe" for r in batches[-1]),
              "Paid task replayed on clean restart")
    for name in AWARDS:
        rows = [r for r in attempts if r.name == name]
        check(rows and rows[0].phase == "entry" and fresh(rows[0]), f"Missing fresh {name} payout")
        verify_plan(rows, name)
        failures = [r for r in rows if r.action == "throw"]
        phases = [r.phase for r in failures]
        expected = ["xp"] if saved else ["xp", "reported"]
        check(phases == (expected if name == MEDIC else ["resource"]), f"Wrong exceptions for {name}: {phases}")
        cleared = single(rows, name, "cleared")
        if saved:
            check_saved_retry(batches, name)
            check(failures[0].pid == batches[0][0].pid and cleared.pid == batches[1][0].pid,
                  f"{name} must be interrupted before the save and settled in the next process")
        for failure in failures:
            check_fault(failure)
            after = rows[rows.index(failure) + 1:rows.index(cleared)]
            check(any(r.phase == "entry" for r in after), f"No retry after {failure.phase}")
        check(any(r.phase == "reported" for r in rows[:rows.index(cleared)]), "Missing report before cleanup")
        # Attempts may repeat callbacks, but never a grant. Inventory must also
        # retain the original object from the first interrupted transfer.
        for row in rows:
            check(all(0 <= now <= final for now, final in zip(balances(row), AWARDS[name]))
                  and set(inventory(row)) <= set(inventory(cleared))
                  and len(inventory(row)) == len(set(inventory(row)))
                  and row.report in ("", cleared.report), f"Extra or changed reward for {name}")
        after = rows[rows.index(cleared) + 1:]
        check(after and all(r.phase == "dashboard" for r in after), f"Missing readback or replay for {name}")
        for row in after:
            check_readback(row, cleared)
        if len(batches) > (2 if saved else 1):
            check_readback(single(batches[-1], name, "dashboard"), cleared)
    print("PASS  Interrupted grants recovered exactly once", "across a save" if saved else "in one process")


def audit_story(path):
    """Start after the clean patrol/hunt readback. Include both timed exits."""
    runs = defaultdict(list)
    owners, identities = set(), {}
    for line in path.read_text(encoding="utf-8").splitlines():
        r = Row(*line.split("\t"))
        owners.add(r.leader)
        check(r.name in AWARDS and identities.setdefault(r.name, r.oid) == r.oid, "Changed story participant")
        runs[r.pid].append(r)
    check(len(owners) == 1 and len(set(identities.values())) == 2 and len(runs) == 3, "Wrong story sessions")
    timer, chain, final = runs.values()
    for rows, name, stage in ((timer, MEDIC, "reported"), (chain, HUNTER, "planned")):
        check((rows[-1].name, rows[-1].phase, rows[-1].action) == (name, stage, "cut")
              and all(r.action == "observe" for r in rows[:-1]), "Wrong timed interruption")
    check(all(r.action == "observe" for r in final), "Final recovery interrupted")
    for rows in (timer, chain, final):
        beacon = single([r for r in rows if r.task == "beacon"], MEDIC, "reported")
        check(balances(beacon) == (572, 0, 6) and beacon.report == timer[-1].report
              and beacon.start == timer[-1].start and beacon.end == timer[-1].end,
              "Changed or missing beacon payout")
    check(not any(r.task == "rescue" for r in chain), "Second chapter started settling before timer exit")
    check(balances(chain[-1]) == (47, 470, 1), "Patrol reward applied before plan")
    # This novice brawler is level 2 (17 units per stack) and earns 352
    # patrol XP on top of 47 from hunting. The medic is level 1.
    for name, jobs, wanted in ((MEDIC, ["beacon", "rescue"], (858, 0, 12)), (HUNTER, ["relay"], (399, 470, 3))):
        verify_plan(final, name, "xp")
        for phase in ("entry", "xp", "reported"):
            check([r.task for r in final if r.name == name and r.phase == phase] == jobs, "Wrong replay order")
        paid = [r for r in final if r.name == name and r.phase == "reported"][-1]
        check(balances(paid) == wanted, "Wrong final balances")
        dashboards = [r for r in final if r.name == name and r.phase == "dashboard"]
        check(dashboards, "Missing story dashboard")
        for dashboard in dashboards:
            check_readback(dashboard, paid)
        if name == HUNTER:
            check(inventory(paid) == inventory(chain[-1]) and paid.start == chain[-1].start
                  and paid.end == chain[-1].end, "Changed hunt stacks or patrol")
    print("PASS  Story replayed in order, dispatch-only job and planned patrol recovered once")


def audit(path, mode="crash"):
    if mode == "story":
        return audit_story(path)
    batches, durable = read_trace(path, mode != "crash")
    if mode != "saved":
        check(all(r.phase != "queued" for rows in batches for r in rows), "Use --saved-exceptions for shutdown traces")
    if mode in ("crash", "combined"):
        audit_crashes(batches, durable, mode == "combined")
    else:
        audit_exceptions(batches, mode == "saved")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--story", action="store_const", dest="mode", const="story",
                       help="Check the two timed exits, replay order and final balances.")
    group.add_argument("--combined", action="store_const", dest="mode", const="combined",
                       help="Four process exits, then the three exceptions during recovery, then clean restart.")
    group.add_argument("--exceptions", action="store_const", dest="mode", const="exceptions",
                       help="Inject xp and reported for care, resource for brawl. Retry without restarting.")
    group.add_argument("--saved-exceptions", action="store_const", dest="mode", const="saved",
                       help="Inject xp and resource, save before retry, restart to settle.")
    args = parser.parse_args()
    try:
        audit(args.trace, args.mode or "crash")
    except (ValueError, TypeError) as error:
        parser.error(str(error))
