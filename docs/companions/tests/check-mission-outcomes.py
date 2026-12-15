"""Audit completed crew-setbacks batches for one medic on a private sandbox."""
import argparse
import json
import re
from pathlib import Path


def check(condition, message):
    if not condition:
        raise ValueError(message)


def capture(pattern, text):
    match = re.search(pattern, text)
    check(match, f"Missing {pattern!r} in {text!r}")
    return match[1]


def audit(runs):
    previous = None
    identity = None
    rewards = {}
    for run in runs:
        report = json.loads((run / "report.json").read_text(encoding="utf-8"))
        check(report["target"].startswith("sandbox:") and report["scenario"].startswith("companion/crew-setbacks")
              and report["failed"] == 0 and report["matched"] >= 26, f"Incomplete scenario in {run}")
        pending = None
        risk = None
        readings = 0
        for line in (run / "events.jsonl").read_text(encoding="utf-8").splitlines():
            event = json.loads(line)
            text = event.get("text", "")
            if event["kind"] == "sui" and event.get("title") == "Party dashboard":
                name = capture(r"Party dashboard \| (\w+) is in your datapad", text)
                who = report["target"], report["tester"], name
                if identity is None:
                    identity = who
                check(identity == who, "Character or sandbox changed")
                trust = int(capture(r"Trust (\d+)/100", text))
                xp = re.search(r"Combat XP: (\d+)", text)
                state = trust, int(xp[1]) if xp else 0
                if readings == 0:
                    check(previous is None or state == previous, "State changed between batches")
                else:
                    check(pending is not None, "Missing mission report")
                    setback, amount = pending
                    expected = (previous[0] + (0 if setback else 3), previous[1] + amount)
                    check(state == expected, f"Expected trust and XP {expected}, saw {state}")
                    rewards.setdefault(setback, []).append(amount)
                    print(f"{name} risk {risk}% {'setback' if setback else 'success'} +{amount} XP, "
                          f"trust {trust}, combat XP {state[1]}")
                    pending = risk = None
                previous = state
                readings += 1
            elif event["kind"] == "sui" and "Mission board | Trust" in text:
                check(readings and risk is None and pending is None, "Unexpected mission board")
                risk = int(capture(r"Salvage escort [^%]+? (\d+)% setback", text))
                trust = previous[0]
                check(int(capture(r"Mission board \| Trust (\d+)/100", text)) == trust, "Stale trust on board")
                check(risk == (20 if trust >= 12 else 25 if trust >= 6 else 30), "Wrong risk for trust tier")
            elif event["kind"] == "system" and " is back from Salvage escort " in text:
                check(risk is not None and pending is None and text.startswith(identity[2] + " "),
                      "Unexpected or duplicate return")
                amount = int(capture(r"(\d+) Combat experience[.]", text))
                setback = "Half XP, no trust." in text
                check(amount > 0 and ("Trust +" not in text if setback else text.endswith("Trust +3.")),
                      "Incorrect or contradictory reward message")
                pending = setback, amount
        check(readings == 6 and pending is None and risk is None, "Expected five settled missions")
    check(len(rewards) == 2, "Need both outcomes. Repeat with the same medic and supply all passing runs in order.")
    full = rewards[False][0]
    check(set(rewards[False]) == {full} and set(rewards[True]) == {full // 2},
          "Setback must pay half the uncapped award, rounded down for this fixture")
    print(f"PASS  Success count {len(rewards[False])} at {full} XP, setback count {len(rewards[True])} at {full // 2} XP")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path, nargs="+", help="DevKit result directories in chronological order")
    try:
        audit(parser.parse_args().runs)
    except ValueError as error:
        parser.error(str(error))
