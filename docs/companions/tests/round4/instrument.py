"""Emit two sandbox-only replacement translation units in a NEW directory.

Usage: python instrument.py PATH/TO/MMOCoreORB/src EMPTY_OUTPUT_PATH
Never build these probes into a release. The login adapter runs exactly the
SQL branch of the handler, without networking, session or reservation logic.
"""
from pathlib import Path
import sys

src = Path(sys.argv[1]) / "server"
out = Path(sys.argv[2])
out.mkdir()
login = (src / "login/LoginPacketHandler.cpp").read_text()
sql = login[login.index("int dbDelete = 0;"):login.index("#else // WITH_SWGREALMS_API")]
sql = sql.replace("#ifndef WITH_SWGREALMS_API", "").replace("error()", 'Logger("G2Login").error()')
# The old post-insert verification was a second failure point. The fixed
# path needs no read after an acknowledged write. A disconnect is NOT success.
sql = sql.replace("executeQuery(verifyStatement.toString())",
                  'executeQuery(fault==1 ? String("SELECT * FROM g2_missing_table") : verifyStatement.toString())')
sql = sql.replace("client->disconnect();", "").replace("return;", "return -1;")
# SWG-035 connection reuse. Run one more statement on the SAME pooled
# connection after executeQuery released its lock and before the handler
# reads the INSERT count, as another thread can. Fault 10 (dirty-only OID,
# INSERT matched 0 rows) follows with a 1-row SELECT; fault 11 (saved OID,
# INSERT matched 1 row) follows with a 0-row SELECT. The count must still be
# the INSERT's own. Fault 11 refuses before the fallback read, which would
# otherwise hide a lost positive count.
anchor = "UniqueReference<ResultSet*> inserted(ServerDatabase::instance()->executeQuery("
assert sql.count(anchor) == 1 and sql.count("committed = inserted") == 1
sql = sql.replace(anchor, "auto* connection = ServerDatabase::instance();\n"
                  "        UniqueReference<ResultSet*> inserted(connection->executeQuery(")
sql = sql.replace("committed = inserted", """
        if (fault == 10 || fault == 11) {
            UniqueReference<ResultSet*> other(connection->executeQuery(
                fault == 10 ? "SELECT 1" : "SELECT 1 FROM DUAL WHERE FALSE"));
            if (other == nullptr || other->size() != (fault == 10 ? 1u : 0u))
                return -2;
            if (fault == 11 && (inserted == nullptr || inserted.get()->getRowsAffected() != 1))
                return -1;
        }
        committed = inserted""")
signature = "int g2Delete(uint32 accountId, uint32 ServerId, uint64 charId, int fault)"
(out / "LoginPacketHandler.cpp").write_text(
    login + "\n" + signature + " {\n" + sql + "\nreturn dbDelete;\n}\n")

manager = (src / "zone/managers/companion/AccountCompanionManager.cpp").read_text()
probe = Path(__file__).with_name("probe.inc").read_text()
anchor = 'if (verb == "status") {'
assert manager.count(anchor) == 1
manager = manager.replace(anchor, probe + anchor)
anchor = '#include "CompanionSummon.h"'
manager = manager.replace(anchor, anchor + "\n" + signature + ";\n#include <atomic>\nstatic thread_local bool failSettlement = false;")
index = manager.index("!onAccountRoster(", manager.index("AccountCompanionManager::finishTask("))
manager = manager[:index] + "failSettlement || " + manager[index:]
(out / "AccountCompanionManager.cpp").write_text(manager)
