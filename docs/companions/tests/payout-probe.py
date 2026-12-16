"""Build a private companion payout probe, optionally for the codex-save43 shutdown drill."""
import argparse
from pathlib import Path

PROBE = r"""
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <unistd.h>

// Test build only. Refuse to arm anywhere except this disposable sandbox.
static void payoutProbe(CreatureObject* member, const char* phase) {
    char cwd[4096], exe[4096];
    const std::string expected = "/opt/swgemu-sandbox/@SANDBOX@/bin";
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
    // Each file is an independent one-shot marker. A process can throw at
    // several stages of the same assignment, but never twice from one file.
    auto matches = [&](const std::string& file) {
        std::ifstream flag(file);
        std::string target, stage;
        return (flag >> target >> stage) && target == name.toCharArray() && stage == phase;
    };
    const std::string stage(phase);
    const bool injectable = stage == "xp" || stage == "resource" || stage == "reported" || stage == "planned";
    const bool cut = (injectable || stage == "cleared") && matches("payout.cut");
    const std::string marker = "payout.throw." + stage;
    const bool interrupt = !cut && injectable && matches(marker);
    std::ofstream out("log/payout-proof.tsv", std::ios::app);
    if (!out.good())
        return;
    const bool exiting = cut && unlink("payout.cut") == 0;
    const bool throwing = interrupt && unlink(marker.c_str()) == 0;
    out << getpid() << '\t' << name.toCharArray() << '\t' << member->getObjectID() << '\t'
        << leader.toCharArray() << '\t' << phase << '\t' << fields << '\t'
        << field("task").toCharArray() << '\t' << field("task_start").toCharArray() << '\t'
        << field("task_end").toCharArray() << '\t' << ghost->getExperience("combat_general") << '\t'
        << ghost->getExperience("combat_meleespecialize_unarmed") << '\t'
        << field(String("trust_") + leader).toCharArray() << '\t' << stacks.str() << '\t'
        << field("last_report").toCharArray() << '\t' << (exiting ? "cut" : throwing ? "throw" : "observe") << std::endl;
    if (exiting && out.good())
        std::_Exit(86);
    if (throwing && out.good()) {
@BEFORE_THROW@        throw std::runtime_error("private payout probe at " + stage);
    }
}
"""


def instrument(src, shutdown_save=False):
    def replace(needle, replacement):
        nonlocal src
        if src.count(needle) != 1:
            raise ValueError(f"Review payout probe location {needle!r}")
        src = src.replace(needle, replacement)

    boundary = "static void payoutBoundary(CreatureObject*, const char*) {}"
    durable = boundary in src
    sandbox = "codex-durable100" if durable else "codex-pay43"
    before_throw = ""
    declarations = ""
    if shutdown_save:
        if not durable:
            raise ValueError("The shutdown drill requires retry-capable companion tasks")
        # Only a one-shot exception inside the guarded test process widens
        # this thread's next retry window. Keep the real scheduler and save.
        sandbox = "codex-save43"
        declarations = "static thread_local bool payoutHoldRetry = false;\n"
        before_throw = "        payoutHoldRetry = true;\n"
        replace('}, "CompanionPayoutRetry", 2000);',
                '}, "CompanionPayoutRetry", payoutHoldRetry ? 180000 : 2000);\n'
                '        if (payoutHoldRetry) {\n'
                '            payoutHoldRetry = false;\n'
                '            payoutProbe(character, "queued");\n'
                '        }')
    probe = declarations + PROBE.replace("@SANDBOX@", sandbox).replace("@BEFORE_THROW@", before_throw)
    declaration = "const String AccountCompanionManager::MOBILE_TEMPLATE"
    replace(declaration, probe + "\n" + declaration)
    where = 'detail << "\\nSkill points: " << alt->getSkillPoints()'
    replace(where, 'payoutProbe(character, "dashboard");\n\t\t' + where)
    if durable:
        replace(boundary, 'static void payoutBoundary(CreatureObject* member, const char* phase) { payoutProbe(member, phase); }')
        return src

    # Reproduce the pre-fix drill from its original source revision.
    start = "Optional<String> AccountCompanionManager::finishTask(CreatureObject* character, bool early) {"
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
    return src


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scratch", type=Path, help="Existing private build directory outside the checkout")
    parser.add_argument("--shutdown-save", action="store_true",
                        help="Target codex-save43 and give injected failures 180 seconds before retry")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[3]
    source = root / "MMOCoreORB/src/server/zone/managers/companion/AccountCompanionManager.cpp"
    dest = args.scratch.resolve() / source.name
    if root in dest.parents:
        parser.error("Use a private build directory outside the checkout")
    body = instrument(source.read_text(encoding="utf-8"), args.shutdown_save)
    with dest.open("x", encoding="utf-8") as f:
        f.write(body)
