/*
 * PlayParse.h
 *
 * Reads the parts of server messages the test client reports: prose packages (string id + %TU/%TT/%TO/%DI),
 * chat, combat spam, conversations. Every reader is defensive: a message it cannot follow gives what it got so far.
 */

#ifndef PLAYPARSE_H_
#define PLAYPARSE_H_

#include "engine/engine.h"
#include "engine/util/JSONSerializationType.h"
#include "client/play/PlayEvents.h"

namespace PlayParse {

inline std::string str(const String& s) {
	return std::string(s.toCharArray());
}

inline std::string ustr(const UnicodeString& s) {
	return std::string(s.toString().toCharArray());
}

inline bool more(Message* pack, int bytes) {
	return pack->getOffset() + bytes <= pack->size();
}

// One %TU / %TT / %TO slot: object id, string id, unicode text.
inline JSONSerializationType parseSlot(Message* pack) {
	JSONSerializationType slot;
	uint64 oid = pack->parseLong();
	String file, key;
	pack->parseAscii(file);
	pack->parseInt();
	pack->parseAscii(key);
	UnicodeString text;
	pack->parseUnicode(text);

	std::string shown = ustr(text);
	if (shown.empty() && !file.isEmpty())
		shown = "@" + str(file) + ":" + str(key);
	if (shown.empty() && oid != 0)
		shown = PlayEvents::instance().nameOf(oid);
	if (oid != 0) slot["oid"] = oid;
	if (!file.isEmpty()) slot["sid"] = "@" + str(file) + ":" + str(key);
	slot["text"] = shown;
	return slot;
}

/**
 * A prose package as ChatParameter::insertToMessage writes it: short, byte type, int, then (type 1)
 * file, int, key, TU, TT, TO, int DI, float DF, byte. Fills ev["sid"], ev["tu"/"tt"/"to"], ev["di"]
 * and returns the text expectations match against: "@file:key TU=... TT=... TO=... DI=n".
 */
inline std::string parseProse(Message* pack, JSONSerializationType& ev) {
	std::string text;
	try {
		pack->parseShort();
		uint8 type = pack->parseByte();
		pack->parseInt();

		if (type != 1) {
			ev["oobType"] = type;
			return "(waypoint)";
		}

		String file, key;
		pack->parseAscii(file);
		pack->parseInt();
		pack->parseAscii(key);
		text = "@" + str(file) + ":" + str(key);
		ev["sid"] = text;

		const char* names[] = {"tu", "tt", "to"};
		const char* labels[] = {"TU", "TT", "TO"};
		for (int i = 0; i < 3; ++i) {
			JSONSerializationType slot = parseSlot(pack);
			std::string shown = slot["text"].get<std::string>();
			if (!shown.empty() || slot.contains("oid")) {
				ev[names[i]] = slot;
				text += std::string(" ") + labels[i] + "=" + shown;
			}
		}

		int di = (int) pack->parseInt();
		if (di != 0) {
			ev["di"] = di;
			text += " DI=" + std::to_string(di);
		}
	} catch (...) {
		ev["partial"] = true;
	}
	return text;
}

// ChatSystemMessage: byte display, unicode text, int OOB size (words), prose package.
inline void systemMessage(Message* pack) {
	JSONSerializationType ev;
	std::string text;
	try {
		ev["display"] = pack->parseByte();
		UnicodeString message;
		pack->parseUnicode(message);
		text = ustr(message);
		uint32 oob = pack->parseInt();
		if (oob > 0) {
			std::string prose = parseProse(pack, ev);
			text = text.empty() ? prose : text + " " + prose;
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["text"] = text;
	PlayEvents::instance().add("system", ev);
}

inline void instantMessage(Message* pack) {
	JSONSerializationType ev;
	try {
		String game, galaxy, name;
		UnicodeString message;
		pack->parseAscii(game);
		pack->parseAscii(galaxy);
		pack->parseAscii(name);
		pack->parseUnicode(message);
		ev["from"] = str(name);
		ev["text"] = ustr(message);
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("tell", ev);
}

// SpatialChat (0xF4): sender, target, unicode text (or, when empty, a prose package after the chat fields)
inline void spatialChat(Message* pack) {
	JSONSerializationType ev;
	std::string text;
	try {
		uint64 sender = pack->parseLong();
		uint64 target = pack->parseLong();
		ev["from"] = sender;
		ev["fromName"] = PlayEvents::instance().nameOf(sender);
		if (target != 0) ev["to"] = target;
		UnicodeString message;
		pack->parseUnicode(message);
		text = ustr(message);
		pack->parseShort();
		ev["chatType"] = pack->parseShort();
		ev["mood"] = pack->parseShort();
		pack->parseByte();
		pack->parseByte();
		if (text.empty() && more(pack, 4)) {
			uint32 oob = pack->parseInt();
			if (oob > 0)
				text = parseProse(pack, ev);
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["text"] = text;
	PlayEvents::instance().add("chat", ev);
}

// CombatAction (0xCC) can identify a target even when a state-only action
// generates no combat spam. Record the first defender, not a damage result.
inline void combatAction(Message* pack) {
	// The common header is 25 bytes, followed by at least 11 per defender.
	if (!more(pack, 36))
		return;

	uint32 animation = pack->parseInt();
	uint64 attacker = pack->parseLong();
	pack->parseLong(); // weapon
	pack->parseByte(); // posture
	pack->parseByte(); // trails
	pack->parseByte();
	if (pack->parseShort() == 0)
		return;
	uint64 defender = pack->parseLong();
	if (!attacker || !defender)
		return;

	PlayEvents& pe = PlayEvents::instance();
	JSONSerializationType ev;
	ev["animation"] = animation;
	ev["attacker"] = attacker;
	ev["defender"] = defender;
	ev["attackerName"] = pe.nameOf(attacker);
	ev["defenderName"] = pe.nameOf(defender);
	ev["text"] = "TU=" + ev["attackerName"].get<std::string>() + " TT=" + ev["defenderName"].get<std::string>();
	pe.add("combatAction", ev);
}

// CombatSpam (0x134): attacker, defender, weapon, damage, string id, colour, unicode text.
inline void combatSpam(Message* pack) {
	JSONSerializationType ev;
	std::string text;
	try {
		uint64 attacker = pack->parseLong();
		uint64 defender = pack->parseLong();
		uint64 weapon = pack->parseLong();
		int damage = (int) pack->parseInt();
		String file, key;
		pack->parseAscii(file);
		pack->parseInt();
		pack->parseAscii(key);
		ev["color"] = pack->parseByte();
		UnicodeString custom;
		pack->parseUnicode(custom);

		PlayEvents& pe = PlayEvents::instance();
		ev["attacker"] = attacker; ev["attackerName"] = pe.nameOf(attacker);
		ev["defender"] = defender; ev["defenderName"] = pe.nameOf(defender);
		if (weapon) ev["weapon"] = weapon;
		ev["damage"] = damage;
		if (!file.isEmpty()) {
			ev["sid"] = "@" + str(file) + ":" + str(key);
			text = ev["sid"].get<std::string>() + " TU=" + pe.nameOf(attacker) + " TT=" + pe.nameOf(defender) + " DI=" + std::to_string(damage);
		} else {
			text = ustr(custom);
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["text"] = text;
	PlayEvents::instance().add("combat", ev);
}

inline void flyText(Message* pack) {
	JSONSerializationType ev;
	try {
		uint64 oid = pack->parseLong();
		String file, key;
		pack->parseAscii(file);
		pack->parseInt();
		pack->parseAscii(key);
		ev["oid"] = oid;
		ev["text"] = "@" + str(file) + ":" + str(key);
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("flytext", ev);
}

// NpcConversationMessage (0xDF): plain unicode text, or a prose package.
inline void npcSays(Message* pack) {
	JSONSerializationType ev;
	std::string text;
	int at = pack->getOffset();
	bool printable = false;
	try {
		UnicodeString message;
		pack->parseUnicode(message);
		text = ustr(message);
		printable = !text.empty();
		for (char c : text)
			if ((unsigned char) c < 9) printable = false;
	} catch (...) {
	}
	try {
		if (!printable) {
			pack->setOffset(at);
			pack->parseInt();   // size
			pack->parseShort(); // unknown, then the prose package
			text = parseProse(pack, ev);
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["text"] = text;
	PlayEvents::instance().add("npc", ev);
}

// StringList (0xE0): conversation options.
inline void npcOptions(Message* pack) {
	JSONSerializationType ev;
	JSONSerializationType options = JSONSerializationType::array();
	std::string text;
	try {
		uint8 count = pack->parseByte();
		for (int i = 0; i < count && more(pack, 4); ++i) {
			UnicodeString option;
			pack->parseUnicode(option);
			options.push_back(ustr(option));
			text += (i ? " | " : "") + ustr(option);
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["options"] = options;
	ev["text"] = text;
	PlayEvents::instance().add("options", ev);
}

// CommandQueueRemove (0x117): the server finished (or refused) one of our commands.
inline void commandDone(Message* pack) {
	JSONSerializationType ev;
	try {
		ev["count"] = pack->parseInt();
		ev["cooldown"] = pack->parseFloat();
		ev["error"] = pack->parseInt();
		ev["state"] = pack->parseInt();
		ev["text"] = "command " + std::to_string(ev["count"].get<uint32>()) + " error=" + std::to_string(ev["error"].get<uint32>());
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("cmddone", ev);
}

// DataTransform (0x71) for our own object: counter, direction, position.
// Returns the server's movement counter (0 if unreadable): the caller acks it like the real client does.
inline uint32 selfTransform(Message* pack, uint64 oid, bool withParent) {
	uint32 counter = 0;
	try {
		counter = pack->parseInt();
		uint64 parent = withParent ? pack->parseLong() : 0;
		for (int i = 0; i < 4; ++i) pack->parseFloat();
		float x = pack->parseFloat(), z = pack->parseFloat(), y = pack->parseFloat();
		PlayEvents::instance().objectMoved(oid, x, z, y, parent, counter, true);
		JSONSerializationType ev;
		ev["x"] = x; ev["z"] = z; ev["y"] = y;
		if (parent) ev["cell"] = parent;
		ev["text"] = "moved to " + std::to_string((int) x) + " " + std::to_string((int) y);
		PlayEvents::instance().add("moved", ev);
	} catch (...) {
	}
	return counter;
}

// Baseline 3 of any tangible starts with complexity, string id, custom name.
inline void baseline3Name(Message* pack, uint64 oid) {
	try {
		pack->parseFloat();
		String file, key;
		pack->parseAscii(file);
		pack->parseInt();
		pack->parseAscii(key);
		UnicodeString custom;
		pack->parseUnicode(custom);
		std::string name = ustr(custom);
		if (name.empty() && !file.isEmpty())
			name = "@" + str(file) + ":" + str(key);
		if (!name.empty())
			PlayEvents::instance().objectNamed(oid, name);
	} catch (...) {
	}
}

// ===== Space (JTL) =====

constexpr float PACKED_POS = 8000.f / 32767.f;

// ShipUpdateTransformMessage (0x76026FB9): uint16 ship id, int8 W X Y Z, int16 x z y, int16 speed, uint16 vel dir,
// int8 yaw pitch roll rates, uint32 counter. Our own ship coming back far from where we put it means the server moved us.
inline void shipTransform(Message* pack) {
	try {
		int id = (uint16) pack->parseShort();
		for (int i = 0; i < 4; ++i) pack->parseByte();
		float x = (int16) pack->parseShort() * PACKED_POS;
		float z = (int16) pack->parseShort() * PACKED_POS;
		float y = (int16) pack->parseShort() * PACKED_POS;
		PlayEvents& pe = PlayEvents::instance();
		// Where we last put our own ship, to tell an echo of our own update from a server correction.
		uint64 known = pe.shipOid(id);
		PlayObject prev;
		bool hadOwn = known != 0 && known == pe.containerOf(pe.self) && pe.position(known, prev);
		uint64 oid = pe.shipMoved(id, x, z, y);
		{
			JSONSerializationType mv;
			mv["shipId"] = id; mv["ship"] = oid; mv["x"] = x; mv["z"] = z; mv["y"] = y;
			mv["text"] = "ship " + std::to_string(id) + (oid ? "" : " (unknown id)") + " at " + std::to_string((int) x) + " " + std::to_string((int) z) + " " + std::to_string((int) y);
			pe.add("moved", mv);
		}
		float off = hadOwn ? std::sqrt((prev.x - x) * (prev.x - x) + (prev.z - z) * (prev.z - z) + (prev.y - y) * (prev.y - y)) : 1e9f;
		// The server echoes our accepted updates back; only a position more than 25 m off ours is a correction.
		if (oid != 0 && oid == pe.containerOf(pe.self) && off > 25.f) {
			JSONSerializationType ev;
			ev["ship"] = oid; ev["x"] = x; ev["z"] = z; ev["y"] = y;
			ev["text"] = "own ship placed at " + std::to_string((int) x) + " " + std::to_string((int) z) + " " + std::to_string((int) y);
			pe.add("shipsync", ev);
		}
	} catch (...) {
	}
}

// SHIP baseline 3: float, string id, unicode name, int volume, ascii customization, int list, int options ...
inline void shipBaseline3(Message* pack, uint64 oid) {
	try {
		pack->parseFloat();
		String a; pack->parseAscii(a); pack->parseInt(); pack->parseAscii(a);
		UnicodeString u; pack->parseUnicode(u);
		pack->parseInt();
		pack->parseAscii(a);
		uint32 n = pack->parseInt(); pack->parseInt();
		for (uint32 i = 0; i < n && i < 100; ++i) pack->parseInt();
		PlayEvents::instance().setOptions(oid, pack->parseInt());
	} catch (...) {
	}
}

// SHIP baseline 6: int flags, defender list (int size, int counter, longs), uint16 unique id, ...
inline void shipBaseline6(Message* pack, uint64 oid) {
	try {
		pack->parseInt();
		uint32 n = pack->parseInt();
		pack->parseInt();
		for (uint32 i = 0; i < n && i < 1000; ++i) pack->parseLong();
		int id = (uint16) pack->parseShort();
		PlayEvents::instance().setShipId(oid, id);
	} catch (...) {
	}
}

// CreateProjectileMessage from the server (0xB88AF9A5): a ship near us fired. uint16 ship id, byte weapon, ...
inline void shipShot(Message* pack) {
	try {
		int id = (uint16) pack->parseShort();
		int weapon = pack->parseByte();
		PlayEvents& pe = PlayEvents::instance();
		uint64 oid = pe.shipOid(id);
		bool mine = oid != 0 && oid == pe.containerOf(pe.self);
		JSONSerializationType ev;
		ev["shipId"] = id; ev["ship"] = oid; ev["weapon"] = weapon; ev["mine"] = mine;
		ev["text"] = std::string(mine ? "own ship" : "ship " + std::to_string(oid ? oid : (uint64) id)) + " fired weapon " + std::to_string(weapon);
		pe.add("shot", ev);
	} catch (...) {
	}
}

// SHIP delta 6: short count, then (short index, value) pairs. Reads the simple leading fields and stops at the
// first one it cannot size; index 2 is the ship's short id.
inline void shipDelta6(Message* pack, uint64 oid) {
	try {
		uint16 count = pack->parseShort();
		for (int i = 0; i < count; ++i) {
			uint16 index = pack->parseShort();
			if (index == 2) { PlayEvents::instance().setShipId(oid, (uint16) pack->parseShort()); return; }
			else if (index == 0 || index == 13) pack->parseInt();
			else if (index >= 3 && index <= 11) pack->parseFloat();
			else if (index == 12) pack->parseLong();
			else return;
		}
	} catch (...) {
	}
}

// OnShipHit (object controller 0x432 on the ship that was hit): float dir x y z, int hit type, float new %, float old %.
inline void shipHit(Message* pack, uint64 oid) {
	JSONSerializationType ev;
	try {
		for (int i = 0; i < 3; ++i) pack->parseFloat();
		int type = (int) pack->parseInt();
		float now = pack->parseFloat(), before = pack->parseFloat();
		const char* types[] = {"shield", "armor", "component", "chassis"};
		PlayEvents& pe = PlayEvents::instance();
		ev["ship"] = oid; ev["hit"] = type; ev["now"] = now; ev["before"] = before;
		ev["mine"] = oid == pe.containerOf(pe.self);
		ev["text"] = std::string(ev["mine"].get<bool>() ? "own ship" : "ship " + std::to_string(oid)) + " hit "
				+ (type >= 0 && type < 4 ? types[type] : "?") + " " + std::to_string((int) (before * 100)) + "% -> "
				+ std::to_string((int) (now * 100)) + "%";
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("shiphit", ev);
}

inline void shipDestroyed(Message* pack) {
	JSONSerializationType ev;
	try {
		uint64 oid = pack->parseLong();
		PlayEvents& pe = PlayEvents::instance();
		ev["ship"] = oid;
		ev["mine"] = oid == pe.containerOf(pe.self);
		ev["text"] = std::string(ev["mine"].get<bool>() ? "own ship" : "ship " + std::to_string(oid)) + " destroyed";
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("shipdestroyed", ev);
}

inline void shipComponentDestroyed(Message* pack) {
	JSONSerializationType ev;
	try {
		uint64 oid = pack->parseLong();
		int slot = (int) pack->parseInt();
		ev["ship"] = oid; ev["slot"] = slot;
		ev["text"] = "ship " + std::to_string(oid) + " lost component in slot " + std::to_string(slot);
	} catch (...) {
		ev["partial"] = true;
	}
	PlayEvents::instance().add("compdestroyed", ev);
}

// SuiCreatePageMessage (0xD44B7259): int page id, ascii script, commands (byte type, unicode params, ascii params),
// long target, float range, long. List rows are the "Text" of List.dataList.<n>.
inline void suiPage(Message* pack) {
	JSONSerializationType ev;
	JSONSerializationType rows = JSONSerializationType::array();
	std::string title, prompt;
	try {
		int page = (int) pack->parseInt();
		String root;
		pack->parseAscii(root);
		ev["page"] = page;
		ev["script"] = str(root);
		uint32 count = pack->parseInt();
		for (uint32 c = 0; c < count && c < 5000; ++c) {
			pack->parseByte();
			std::vector<std::string> wide, narrow;
			uint32 nw = pack->parseInt();
			for (uint32 i = 0; i < nw && i < 1000; ++i) { UnicodeString u; pack->parseUnicode(u); wide.push_back(ustr(u)); }
			uint32 nn = pack->parseInt();
			for (uint32 i = 0; i < nn && i < 1000; ++i) { String a; pack->parseAscii(a); narrow.push_back(str(a)); }
			if (narrow.size() >= 2 && narrow[1] == "Text" && !wide.empty()) {
				if (narrow[0].rfind("List.dataList.", 0) == 0) rows.push_back(wide[0]);
				else if (narrow[0].find("lblTitle") != std::string::npos) title = wide[0];
				else if (narrow[0].find("lblPrompt") != std::string::npos) prompt = wide[0];
			}
		}
	} catch (...) {
		ev["partial"] = true;
	}
	ev["rows"] = rows;
	ev["title"] = title;
	std::string text = ev.value("script", std::string()) + " | " + title + " | " + prompt;
	for (auto& r : rows) text += " | " + r.get<std::string>();
	ev["text"] = text;
	PlayEvents::instance().add("sui", ev);
}

}

#endif /* PLAYPARSE_H_ */
