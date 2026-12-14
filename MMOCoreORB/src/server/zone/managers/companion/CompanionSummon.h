#ifndef COMPANIONSUMMON_H_
#define COMPANIONSUMMON_H_

#include "engine/engine.h"
#include <mutex>
#include <unordered_set>
#include <unordered_map>

struct PetCallRules {
	static bool allowed(bool privateBuilding, bool factionAllowed) {
		return !privateBuilding && factionAllowed;
	}

	static bool repair(bool owned, bool inWorld, bool active, bool published) {
		return owned && !inWorld && !active && !published;
	}
};

// The existing deletion record survives physical cleanup (db_deleted = 1).
// Compare by galaxy and OID, never name. Both roster sources and the save
// statement must use the same exclusion, even for a pre-delete snapshot.
struct CompanionRoster {
	static String liveRow(const String& alias) {
		return "NOT EXISTS (SELECT 1 FROM deleted_characters tomb WHERE tomb.character_oid = " +
			alias + ".character_oid AND tomb.galaxy_id = " + alias + ".galaxy_id)";
	}
};

// Externally serialized by the manager. No managed references, object
// resolution or reads of mutable device status under the manager lock.
class CompanionPublications {
	struct Entry { uint64 device, body; };
	std::unordered_map<uint64, Entry> entries;
public:
	bool contains(uint64 id) const { return entries.count(id) != 0; }
	void publish(uint64 id, uint64 device, uint64 body) { entries[id] = {device, body}; }
	void remove(uint64 id, uint64 device, uint64 body) {
		auto it = entries.find(id);
		if (it != entries.end() && it->second.device == device && it->second.body == body)
			entries.erase(it);
	}
};

// Summon, task assignment and login-server deletion share this per-character
// exclusion in Core3. Keep the claim until publication, rollback or SQL commit.
class CompanionSummon {
	static std::mutex mutex;
	static std::unordered_set<uint64> pending;
	uint64 id = 0;

public:
	CompanionSummon() = default;
	CompanionSummon(const CompanionSummon&) = delete;
	CompanionSummon& operator=(const CompanionSummon&) = delete;

	~CompanionSummon() {
		if (id != 0) {
			std::lock_guard<std::mutex> lock(mutex);
			pending.erase(id);
		}
	}

	static bool inProgress(uint64 characterID) {
		std::lock_guard<std::mutex> lock(mutex);
		return pending.count(characterID) != 0;
	}

	bool reserve(uint64 characterID);

	template<class Out>
	bool reserve(uint64 characterID, Out isOut) {
		{
			std::lock_guard<std::mutex> lock(mutex);
			if (!characterID || id || !pending.insert(characterID).second)
				return false;
			id = characterID;
		}
		// A prior holder may just have published. Never nest the manager
		// mutex or any object lock inside the reservation mutex.
		return !isOut(characterID);
	}
};

#endif
