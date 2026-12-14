#ifndef COMPANIONSUMMON_H_
#define COMPANIONSUMMON_H_

#include "engine/engine.h"
#include <mutex>
#include <unordered_set>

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
