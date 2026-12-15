#ifndef COMPANIONTASKJOURNAL_H_
#define COMPANIONTASKJOURNAL_H_

#include "engine/util/json.hpp"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include <map>
#include <mutex>
#include <stdexcept>

// This database holds intents only. XP, inventory and the completion cursor
// must remain together in the normal atomic world snapshot. Never write just
// the PlayerObject to disk, or erase an intent at in-memory completion.
namespace CompanionTasks {
using Json = nlohmann::json;

inline String text(const Json& j) {
	return String(j.get<std::string>().c_str());
}

inline String field(PlayerObject* ghost, const String& key) {
	return ghost->getScreenPlayData("account_companion", key);
}

inline void put(PlayerObject* ghost, const String& key, const String& value) {
	ghost->setScreenPlayData("account_companion", key, value);
}

inline uint64 number(PlayerObject* ghost, const String& key) {
	String value = field(ghost, key);
	return value.isEmpty() ? 0 : Long::valueOf(value);
}

inline void clearTask(PlayerObject* ghost) {
	for (const char* name : {"task", "task_spawn", "task_zone", "task_minutes", "task_start",
			"task_progress", "task_attempts", "task_end", "task_seq"})
		ghost->deleteScreenPlayData("account_companion", name);
}

inline LocalDatabase* journalDB() {
	static LocalDatabase* db = [] {
		auto manager = ObjectDatabaseManager::instance();
		auto result = manager->loadLocalDatabase("companion_tasks", true, 0xFFFF, false);
		if (!result)
			throw std::runtime_error("opening companion task journal");
		manager->commitLocalTransaction(); // new database directory entry
		return result;
	}();
	return db;
}

// All access is serialized by the character lock. The first receipt we see
// after boot came from disk. A later one might still be in the process of
// being saved. Only compact the former, retaining successive jobs between saves.
inline uint64 checkpoint(uint64 id, uint64 paid) {
	static std::mutex mutex;
	static std::map<uint64, uint64> receipts;
	std::lock_guard<std::mutex> lock(mutex);
	return receipts.emplace(id, paid).first->second;
}

class Journal {
	PlayerObject* ghost;
	ObjectOutputStream key;
	Json jobs = Json::array();
	uint64 paid;
	size_t index = 0;

public:
	explicit Journal(CreatureObject* character) : ghost(character->getPlayerObject()),
			paid(number(ghost, "task_paid")) {
		if (!character->isLockedByCurrentThread())
			throw std::runtime_error("unlocked companion journal access");
		uint64 id = character->getObjectID();
		uint64 account = ghost->getAccountID();
		uint64 playerID = ghost->getObjectID();
		TypeInfo<uint64>::toBinaryStream(&id, &key);
		TypeInfo<uint64>::toBinaryStream(&account, &key);
		TypeInfo<uint64>::toBinaryStream(&playerID, &key);
		uint64 confirmed = checkpoint(id, paid);
		ObjectInputStream data;
		int rc = journalDB()->getData(&key, &data, DB_READ_COMMITTED);
		if (rc == DB_NOTFOUND)
			return;
		if (rc != 0)
			throw std::runtime_error("reading companion task journal");
		jobs = Json::parse(std::string(data.getBuffer(), data.size()));
		if (!jobs.is_array())
			throw std::runtime_error("invalid companion task journal");
		uint64 previous = 0;
		size_t drop = 0;
		for (const auto& job : jobs) {
			uint64 seq = job.at("seq").get<uint64>();
			if (!seq || (previous && seq != previous + 1) || (!previous && seq > paid + 1))
				throw std::runtime_error("nonconsecutive companion tasks");
			previous = seq;
			if (seq <= confirmed && seq <= paid)
				++drop;
			if (seq <= paid)
				++index;
		}
		if (drop) {
			jobs.erase(jobs.begin(), jobs.begin() + drop);
			index -= drop;
		}
	}

	bool pending() const { return index < jobs.size(); }

	Json& current() { return jobs.at(index); }

	void append(Json job) {
		if (pending())
			throw std::runtime_error("overlapping companion tasks");
		job["seq"] = paid + 1;
		jobs.push_back(std::move(job));
	}

	void commit() {
		auto raw = jobs.dump();
		ObjectOutputStream data;
		data.writeStream(raw.data(), raw.size());
		auto db = journalDB();
		auto manager = ObjectDatabaseManager::instance();
		auto txn = manager->startTransaction();
		if (!txn)
			throw std::runtime_error("starting companion task commit");
		try {
			if (db->tryPutData(&key, &data, txn) != 0)
				throw std::runtime_error("writing companion task");
		} catch (...) {
			txn->abort();
			throw;
		}
		// commitTransaction uses DB_TXN_SYNC and consumes the handle on error too.
		if (manager->commitTransaction(txn) != 0)
			throw std::runtime_error("committing companion task");
	}

	void restore() {
		uint64 active = number(ghost, "task_seq");
		if (active && active <= paid)
			clearTask(ghost); // interrupted after receipt, before cleanup
		if (!pending())
			return; // unjournaled tasks from older servers are adopted at payout
		const auto& job = current();
		if (number(ghost, "task_seq") != paid + 1)
			clearTask(ghost);
		put(ghost, "task_seq", String::valueOf(paid + 1));
		for (const char* k : {"task", "task_spawn", "task_zone", "task_minutes",
				"task_start", "last_owner", "task_end"})
			put(ghost, k, text(job.at(k)));
		if (job.count("plan") && field(ghost, "task_progress").isEmpty())
			put(ghost, "task_progress", "{}");
	}
};
}

#endif
