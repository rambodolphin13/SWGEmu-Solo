#ifndef NAMEDCOMPANIONPARTY_H_
#define NAMEDCOMPANIONPARTY_H_

#include "CompanionSettings.h"
#include <sstream>
#include <vector>

// One versioned PlayerObject value. First names and party labels are single tokens.
struct NamedCompanionParty {
	struct Member {
		uint64 id;
		String name;
		CompanionSettings settings;
	};

	String name;
	std::vector<Member> members;
	bool hasRoleSettings = true;

	static bool validName(const String& label) {
		const std::string value(label.toCharArray());
		return !value.empty() && value.size() <= 24 &&
			value.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-") == std::string::npos;
	}

	static bool roomForCall(int groupSize) {
		return groupSize < 20; // GroupManager::inviteToGroup
	}

	bool encodeForSave(String& previous) const {
		const String candidate = encode();
		NamedCompanionParty decoded;
		if (!decoded.decode(candidate) || decoded.encode() != candidate)
			return false;
		previous = candidate;
		return true;
	}

	static bool canRestore(bool sameSession, bool samePet, bool inWorld, bool online, bool sameAccount) {
		return sameSession && samePet && !inWorld && !online && sameAccount;
	}

	static bool missedGroup(bool currentSummon, bool active, bool joined) {
		return currentSummon && active && !joined;
	}

	String encode() const {
		std::ostringstream out;
		out << (hasRoleSettings ? "2 " : "1 ") << name.toCharArray() << ' ' << members.size();
		for (const auto& m : members) {
			const auto& s = m.settings;
			out << ' ' << m.id << ' ' << m.name.toCharArray() << ' ' << s.fight << ' ' << s.leash
				<< ' ' << s.tank << ' ' << s.specials << ' ' << s.heal << ' ' << s.rest << ' ' << s.loot << ' ' << s.gather;
			if (hasRoleSettings)
				out << ' ' << s.role << ' ' << s.priority << ' ' << s.crowdControl;
		}
		return String(out.str().c_str());
	}

	bool decode(const String& data) {
		std::istringstream in(data.toCharArray());
		std::string label;
		int version, count;
		if (!(in >> version >> label >> count) || (version != 1 && version != 2) || !validName(String(label.c_str())) || count < 1 || count > 10)
			return false;

		NamedCompanionParty parsed;
		parsed.hasRoleSettings = version == 2;
		parsed.name = label.c_str();
		for (int i = 0; i < count; ++i) {
			Member m;
			std::string first;
			auto& s = m.settings;
			if (!(in >> m.id >> first >> s.fight >> s.leash >> s.tank >> s.specials >> s.heal >> s.rest >> s.loot >> s.gather)
					|| !m.id || first.size() > 64 || s.fight < 0 || s.fight >= CompanionSettings::FIGHT_COUNT
					|| s.leash < 16 || s.leash > 64)
				return false;
			if (parsed.hasRoleSettings && (!(in >> s.role >> s.priority >> s.crowdControl)
					|| s.role < 0 || s.role >= CompanionSettings::ROLE_COUNT
					|| s.priority < 0 || s.priority >= CompanionSettings::PRIORITY_COUNT))
				return false;
			for (const auto& other : parsed.members)
				if (other.id == m.id)
					return false;
			m.name = first.c_str();
			parsed.members.push_back(m);
		}
		if (in >> label)
			return false;
		*this = parsed;
		return true;
	}
};

#endif
