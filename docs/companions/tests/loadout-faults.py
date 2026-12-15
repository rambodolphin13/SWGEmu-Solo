"""Generate a disposable VFS header and a companion scenario. Never edit server sources."""
import argparse
import json
from pathlib import Path


def instrument(source):
    def replace(old, new):
        nonlocal source
        if source.count(old) != 1:
            raise ValueError(f"Production loadout code changed, review injection site {old!r}")
        source = source.replace(old, new)

    # In this build only, address a saved set as Fail1-Light, Fail2-Patrol, etc.
    # Other commands and all normal switches keep their original behavior.
    replace("const String& label) {\n\t\tauto ghost", """const String& requested) {
        String label = requested;
        int fault = 0;
        if (action == "equip") {
            for (int i = 1; i <= 4; ++i) {
                String prefix = "Fail" + String::valueOf(i) + "-";
                if (requested.beginsWith(prefix)) {
                    fault = i;
                    label = requested.subString(prefix.length());
                }
            }
        }
        auto ghost""")
    replace("bool& restored) {", "bool& restored, int fault, int& failures) {")
    # A nonexistent slot makes ContainerComponent reject insertion AFTER
    # detaching the actual item. Count only genuine detached failures.
    replace("if (to->transferObject(move.item, move.to, false) && present(to, move.item, move.to))", """
                const bool inject = fault && attempted == size_t(fault == 4 ? 3 : fault);
                bool moved = to->transferObject(move.item, inject ? 4096 : move.to, false);
                if (inject && !moved && move.item->getParent().get() == from &&
                        !present(from, move.item, move.from) && !present(to, move.item, move.to))
                    ++failures;
                if (moved && present(to, move.item, move.to))""")
    replace("if (original->transferObject(undo.item, undo.from, false) && present(original, undo.item, undo.from))", """
                const bool block = fault == 4 && attempted == 0;
                bool returned = original->transferObject(undo.item, block ? 4096 : undo.from, false);
                if (block && !returned && undo.item->getParent().get() == bag &&
                        !present(bag, undo.item, -1) && !present(original, undo.item, undo.from))
                    ++failures;
                if (returned && present(original, undo.item, undo.from))""")
    replace("if (!apply(alt, bag, moves, restored)) {", """
        auto stats = [&]() {
            std::vector<int> result;
            for (int i = 0; i < 3; ++i)
                result.push_back(alt->getEncumbrance(i));
            for (int i = 0; i < 9; ++i)
                result.push_back(alt->getMaxHAM(i));
            return result;
        };
        const auto initial = stats();
        int failures = 0;
        if (!apply(alt, bag, moves, restored, fault, failures)) {
            if (fault) {
                bool safe = moves.size() == 3 && failures == (fault == 4 ? 2 : 1)
                    && restored == (fault != 4) && (fault == 4 || initial == stats());
                for (size_t i = 0; i < moves.size(); ++i) {
                    auto& move = moves[i];
                    int where = fault == 4 && i == 0 ? -1 : move.from;
                    bool carried = bag->hasObjectInContainer(move.item->getObjectID());
                    bool worn = false;
                    for (int j = 0; j < move.item->getArrangementDescriptorSize(); ++j) {
                        auto slots = move.item->getArrangementDescriptor(j);
                        for (int k = 0; k < slots->size(); ++k)
                            if (alt->getSlottedObject(slots->get(k)) == move.item)
                                worn = true;
                    }
                    SceneObject* parent = alt;
                    if (where == -1)
                        parent = bag;
                    safe = safe && carried != worn && present(parent, move.item, where);
                }
                if (safe)
                    owner->sendSystemMessage("Verified detached failure " + requested);
            }""")
    return source


def scenario(base):
    data = json.loads(base)
    data.update(name="companion/loadout-failures", utility=True,
                about="Disposable fault build only. Both gear switches fail after detachment at every move. Then block a rollback, verify inventory fallback, recover and finish the regular identity checks.")
    steps = data["steps"]
    kit = "{alt:kit}"

    def command(label):
        return dict(do="command", command="companion", args=f"loadout {kit} equip {label}")

    def expect(pattern, kind="system"):
        return dict(do="expect", kind=kind, match=pattern, since="last")

    def probe(label, gear, blocked=False):
        result = [dict(do="wait", ms=1200), command(label),
                  expect("Verified detached failure " + label),
                  expect("Loadout failed[.] " + ("Check the companion's gear and inventory" if blocked
                                                else "Previous gear restored")),
                  dict(do="use", target="{device}", radial=72)]
        result += [expect(item, "sui") for item in gear]
        result.append(dict(do="sui", button=1, index=0))
        return result

    light = ["Holding: CDEF Pistol", "Carrying: Bone Armor Left Bracer", "Carrying: D18 Pistol"]
    patrol = ["Carrying: CDEF Pistol", "Wearing: Bone Armor Left Bracer", "Holding: D18 Pistol"]
    for target, gear in (("light", patrol), ("PATROL", light)):
        start = steps.index(command(target))
        tests = []
        for i in range(1, 4):
            tests += probe(f"Fail{i}-{target}", gear)
        if target == "PATROL":
            # The starter was the first item removed. Block its return to hand.
            tests += probe("Fail4-PATROL", ["Carrying: CDEF Pistol", *light[1:]], True)
            tests += [dict(do="wait", ms=1200), command("Light"), expect("Equipped loadout Light")]
        steps[start:start] = tests + [dict(do="wait", ms=1200)]
    return data


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("loadouts", type=Path, help="DevKit/scenarios/companion/loadouts.json")
    parser.add_argument("scratch", type=Path, help="existing isolated test build folder")
    args = parser.parse_args()
    src = Path(__file__).resolve().parents[3] / "MMOCoreORB/src/server/zone/managers/companion/CompanionLoadouts.h"
    header = instrument(src.read_text(encoding="utf-8"))
    run = scenario(args.loadouts.read_text(encoding="utf-8"))
    if args.scratch.resolve() == src.parent or not run["sandboxOnly"]:
        parser.error("use a separate sandbox build directory")
    with (args.scratch / src.name).open("x", encoding="utf-8") as f:
        f.write(header)
    with (args.scratch / "loadout-failures.json").open("x", encoding="utf-8") as f:
        json.dump(run, f, indent=2)
