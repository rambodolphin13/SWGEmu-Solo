"""Add a real DeleteCharacterMessage to a disposable core3client build. Never install on live.

Usage (inside the private build only): python3 packet_client.py PATH/TO/MMOCoreORB/src
Then build core3client and run it with DevKit (client_root) and these environment variables:
  G2_PACKET  anonymous  send the delete before the account login (no session account)
             own        log in, require G2_NAME with G2_OID in this account's list, send
             foreign    log in, require G2_OID to be absent from this account's list, send
  G2_OID, G2_GALAXY, G2_NAME, G2_PORT (the sandbox login port), G2_USER (the account)
Exit codes: 80 reply success, 81 reply failure, 90 guard, 91 no reply in 12 s,
92 list precondition failed, 93 unexpected reply value.
"""
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve() / "client/login"


def inject(file, anchor, code, after=False):
    path = root / file
    text = path.read_text()
    assert text.count(anchor) == 1 and code not in text, (file, anchor)
    path.write_text(text.replace(anchor, anchor + "\n" + code if after else code + "\n" + anchor))


inject("LoginSession.cpp", '#include "ClientCore.h"', "#include <cstdio>\n#include <cstdlib>\n#include <string>\n#include <unistd.h>", after=True)
inject("LoginSession.cpp", '\tinfo(true) << "Creating AccountVersionMessage...";', r"""
	auto g2env = [](const char* name) { const char* v = std::getenv(name); return String(v ? v : ""); };
	const String g2mode = g2env("G2_PACKET");
	auto sendDelete = [&]() {
		if (loginHost != "127.0.0.1" || String::valueOf(loginPort) != g2env("G2_PORT") ||
				g2env("G2_USER").isEmpty() || username != g2env("G2_USER"))
			std::_Exit(90);
		auto* msg = new BaseMessage();
		msg->insertShort(3);
		msg->insertInt(0xE87AD031); // DeleteCharacterMessage
		msg->insertInt(std::stoul(g2env("G2_GALAXY").toCharArray()));
		msg->insertLong(std::stoull(g2env("G2_OID").toCharArray()));
		fprintf(stderr, "G2_PACKET sent mode=%s oid=%s\n", g2mode.toCharArray(), g2env("G2_OID").toCharArray());
		fflush(stderr);
		login->sendMessage(msg);
		sleep(12);
		std::_Exit(91);
	};
	if (g2mode == "anonymous")
		sendDelete();
""")
inject("LoginSession.cpp", '\t\tinfo(true) << "Login process completed successfully.";', r"""
		if (!g2mode.isEmpty()) {
			bool listed = false, present = false;
			for (int i = 0; i < characters.size(); ++i) {
				auto& entry = characters.get(i);
				if (entry.getObjectID() == std::stoull(g2env("G2_OID").toCharArray())) {
					present = true;
					listed = entry.getFirstName() == g2env("G2_NAME") &&
						entry.getGalaxyID() == std::stoul(g2env("G2_GALAXY").toCharArray());
				}
				fprintf(stderr, "G2_PACKET listed %s %llu\n", entry.getFirstName().toCharArray(),
					(unsigned long long)entry.getObjectID());
			}
			if ((g2mode == "own" && listed) || (g2mode == "foreign" && !present))
				sendDelete();
			std::_Exit(92);
		}""", after=True)
inject("LoginPacketHandler.cpp", '\t\tCASE_OPCODE("ErrorMessage");', r"""
		case 0x8268989B: { // DeleteCharacterReplyMessage
			auto reply = pack->parseInt();
			fprintf(stderr, "G2_PACKET reply=%u\n", unsigned(reply));
			fflush(stderr);
			std::_Exit(reply == 0 ? 80 : reply == 1 ? 81 : 93);
		}""")
