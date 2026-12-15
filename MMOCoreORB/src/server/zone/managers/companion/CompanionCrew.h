#ifndef COMPANIONCREW_H_
#define COMPANIONCREW_H_

#include "CompanionSettings.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include <ctime>

// Caller holds the offline character. Trust and story chapters belong to
// a particular pair of characters, never a name or the account as a whole.
namespace CompanionCrew {
	inline String key(uint64 leader, const String& field) {
		return field + "_" + String::valueOf(leader);
	}

	inline int read(CreatureObject* member, uint64 leader, const String& field) {
		auto ghost = member->getPlayerObject();
		if (ghost == nullptr || !leader)
			return 0;
		String value = ghost->getScreenPlayData("account_companion", key(leader, field));
		if (value.isEmpty() || value.length() > 3)
			return 0;
		for (int i = 0; i < value.length(); ++i)
			if (value.charAt(i) < '0' || value.charAt(i) > '9')
				return 0;
		int n = Integer::valueOf(value);
		return n <= 100 ? n : 0;
	}

	inline int gain(CreatureObject* member, uint64 leader, int amount, bool mission = false) {
		auto ghost = member->getPlayerObject();
		if (ghost == nullptr || !leader || amount <= 0)
			return 0;
		int old = read(member, leader, "trust");
		if (old >= 100)
			return 0;
		if (!mission) {
			// Damage and medical rewards can arrive together for the same fight.
			auto stamp = key(leader, "last_adventure");
			String previous = ghost->getScreenPlayData("account_companion", stamp);
			int64 now = (int64)time(nullptr);
			if (!previous.isEmpty() && Long::valueOf(previous) > now - 60)
				return 0;
			ghost->setScreenPlayData("account_companion", stamp, String::valueOf(now));
		}
		int granted = Math::min(100 - old, amount);
		ghost->setScreenPlayData("account_companion", key(leader, "trust"), String::valueOf(old + granted));
		return granted;
	}

	inline String rank(int trust) {
		if (trust >= 12) return "Loyal";
		if (trust >= 6) return "Trusted";
		if (trust >= 2) return "Ally";
		return "New recruit";
	}

	inline String bond(CreatureObject* member, uint64 leader) {
		int trust = read(member, leader, "trust");
		int chapter = read(member, leader, "chapter");
		String line = "Trust " + String::valueOf(trust) + "/100 (" + rank(trust) + ")";
		if (chapter == 0)
			return line + (trust >= 2 ? " | The missing beacon available" : " | The missing beacon at 2 trust");
		if (chapter == 1)
			return line + (trust >= 6 ? " | Last transmission available" : " | Last transmission at 6 trust");
		return line + " | Beacon crew rescued";
	}

	inline String conversation(int personality, int trust, int chapter) {
		if (chapter >= 2)
			return trust >= 12 ? "I kept the beacon's second receiver. It's yours. Wherever you go, I'll answer."
				: "The crew sent a recording from home. Listen. That's everyone who made it off the ridge.";
		if (chapter == 1)
			return "That beacon belonged to my old flight crew. I heard a voice beneath the static. Help me find them.";
		if (trust >= 2)
			return "I picked up a distress code I haven't heard in years. Can I follow it? Look for The missing beacon on the mission board.";
		switch (personality) {
			case CompanionSettings::CAUTIOUS: return "I marked two ways back. We might need the second one.";
			case CompanionSettings::AGGRESSIVE_STYLE: return "Give me the first shift. I hate waiting for trouble to find us.";
			case CompanionSettings::PROTECTIVE: return "Who's taking the rear? I won't leave anyone out there.";
			case CompanionSettings::INDEPENDENT: return "Give me a destination. I'll pick my own trail.";
			default: return "Let's get a few jobs behind us. Then I'll tell you why I left my last crew.";
		}
	}

	struct Mission {
		const char* id;
		const char* title;
		const char* brief;
		int trust, chapter, reward, risk;
	};

	static constexpr Mission missions[] = {
		{"relay", "Relay patrol", "Check rural transmitters. Combat XP", 0, -1, 2, 0},
		{"relief", "Clinic relief", "Treat evacuees. Medical XP, requires Medic", 0, -1, 3, 10},
		{"salvage", "Salvage escort", "Escort a recovery team. Double combat XP", 0, -1, 3, 30},
		{"beacon", "The missing beacon", "Track a familiar signal. Personal mission", 2, 0, 4, 0},
		{"rescue", "Last transmission", "Bring the lost crew home. Personal mission", 6, 1, 6, 0}
	};

	inline const Mission* mission(const String& kind) {
		for (const auto& m : missions)
			if (kind == m.id)
				return &m;
		return nullptr;
	}

	inline bool eligible(const Mission& m, CreatureObject* member, uint64 leader) {
		return read(member, leader, "trust") >= m.trust &&
			(m.chapter < 0 || read(member, leader, "chapter") == m.chapter) &&
			(String(m.id) != "relief" || member->hasSkill("science_medic_novice"));
	}

	inline int risk(const Mission& m, int trust) {
		return Math::max(0, m.risk - (trust >= 12 ? 10 : trust >= 6 ? 5 : 0));
	}
}

#endif
