"""Build a test-only source overlay for companion payout recovery in codex-pay43."""
import argparse
from pathlib import Path

PROBE = r"""
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <unistd.h>

// Test build only. Refuse to arm anywhere except this disposable sandbox.
static void payoutProbe(CreatureObject* member, const char* phase) {
    char cwd[4096], exe[4096];
    const std::string expected = "/opt/swgemu-sandbox/codex-pay43/bin";
    const auto length = readlink("/proc/self/exe", exe, sizeof(exe));
    if (!getcwd(cwd, sizeof(cwd)) || expected != cwd || length <= 0 ||
            std::string(exe, length) != expected + "/core3")
        return;
    auto name = member->getFirstName();
    if (name != "Testcodexcare" && name != "Testcodexbrawl")
        return;
    auto ghost = member->getPlayerObject();
    auto bag = member->getInventory();
    if (ghost == nullptr || bag == nullptr)
        return;
    auto field = [&](const String& k) { return ghost->getScreenPlayData("account_companion", k); };
    auto leader = field("last_owner");
    int fields = 0;
    for (const char* key : {"task","task_start","task_end","task_minutes","task_zone","task_spawn"})
        if (!field(key).isEmpty()) ++fields;
    std::ostringstream stacks;
    for (int i = 0; i < bag->getContainerObjectsSize(); ++i) {
        SceneObject* item = bag->getContainerObject(i);
        if (item != nullptr && item->isResourceContainer()) {
            auto resource = cast<ResourceContainer*>(item);
            stacks << resource->getObjectID() << ":" << resource->getSpawnName().toCharArray()
                   << ":" << resource->getQuantity() << ",";
        }
    }
    std::ifstream flag("payout.cut");
    std::string target, cut;
    flag >> target >> cut;
    bool armed = target == name.toCharArray() && cut == phase &&
        (cut == "cleared" || cut == "xp" || cut == "resource" || cut == "reported");
    std::ofstream out("log/payout-proof.tsv", std::ios::app);
    out << getpid() << '\t' << name.toCharArray() << '\t' << member->getObjectID() << '\t'
        << leader.toCharArray() << '\t' << phase << '\t' << fields << '\t'
        << field("task").toCharArray() << '\t' << field("task_start").toCharArray() << '\t'
        << field("task_end").toCharArray() << '\t' << ghost->getExperience("combat_general") << '\t'
        << ghost->getExperience("combat_meleespecialize_unarmed") << '\t'
        << field(String("trust_") + leader).toCharArray() << '\t' << stacks.str() << '\t'
        << field("last_report").toCharArray() << '\t' << (armed ? "cut" : "observe") << std::endl;
    if (armed && out.good() && unlink("payout.cut") == 0)
        std::_Exit(86);
}
"""


def instrument(src):
    def replace(needle, replacement):
        nonlocal src
        if src.count(needle) != 1:
            raise ValueError(f"Review payout probe location {needle!r}")
        src = src.replace(needle, replacement)

    start = "Optional<String> AccountCompanionManager::finishTask(CreatureObject* character, bool early) {"
    replace("const String AccountCompanionManager::MOBILE_TEMPLATE", PROBE + "\nconst String AccountCompanionManager::MOBILE_TEMPLATE")
    replace(start, start + '\n\tpayoutProbe(character, "entry");')
    for anchor, phase in [
        ("ghost->deleteScreenPlayData(TASK_SCREENPLAY, key);\n\n\t// Called back early", "cleared"),
        ("int gained = playerManager->awardExperience(character, xpType, xp, false);\n\t\tif (setback)", "xp"),
        ("int amount = giveResource(character, spawn, kills * (15 + level));", "resource"),
        ('ghost->setScreenPlayData(TASK_SCREENPLAY, "last_report", result);', "reported"),
    ]:
        first, *rest = anchor.split("\n", 1)
        replacement = first + f'\n\tpayoutProbe(character, "{phase}");'
        if rest:
            replacement += "\n" + rest[0]
        replace(anchor, replacement)
    where = 'detail << "\\nSkill points: " << alt->getSkillPoints()'
    replace(where, 'payoutProbe(character, "dashboard");\n\t\t' + where)
    return src


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scratch", type=Path, help="Existing private build directory outside the checkout")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[3]
    source = root / "MMOCoreORB/src/server/zone/managers/companion/AccountCompanionManager.cpp"
    dest = args.scratch.resolve() / source.name
    if root in dest.parents:
        parser.error("Use a private build directory outside the checkout")
    body = instrument(source.read_text(encoding="utf-8"))
    with dest.open("x", encoding="utf-8") as f:
        f.write(body)
