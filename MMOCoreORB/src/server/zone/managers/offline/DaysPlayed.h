/*
 * DaysPlayed.h
 *
 * Solo (GOALS.md goal 11, OFFLINE-TIME-POLICY.md rule 6, owner 2026-12-10): veteran rewards count the days an
 * account logged in, not calendar days, so a stopped server (or a holiday away) doesn't bank rewards.
 *
 * Kept per account in its own local database ("solo_days_played"): days counted and the last UTC day counted.
 * An account seen for the first time starts at its calendar age, so the switch takes nothing away; from then on
 * only days with a login count. Header-only (a new .cpp would need a CMake reconfigure).
 */

#ifndef DAYSPLAYED_H_
#define DAYSPLAYED_H_

#include "engine/engine.h"

class DaysPlayed : public Singleton<DaysPlayed>, public Logger, public Object {
	Mutex mutex;
	bool started = false;
	LocalDatabase* database = nullptr;

	void startLocked() {
		if (started)
			return;

		started = true;
		database = ObjectDatabaseManager::instance()->loadLocalDatabase("solo_days_played", true);

		if (database == nullptr)
			error() << "could not open the solo_days_played database: veteran rewards use calendar days this run";
	}

	// value = days << 32 | last UTC day counted; 0 = never seen
	uint64 read(uint32 accountID) {
		uint64 key = accountID;
		ObjectOutputStream keyStream;
		TypeInfo<uint64>::toBinaryStream(&key, &keyStream);

		ObjectInputStream data;
		uint64 value = 0;

		if (database->getData(&keyStream, &data) == 0)
			TypeInfo<uint64>::parseFromBinaryStream(&value, &data);

		return value;
	}

	void write(uint32 accountID, uint64 value) {
		uint64 key = accountID;
		ObjectOutputStream* keyStream = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&key, keyStream);

		ObjectOutputStream* data = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&value, data);

		database->putData(keyStream, data);
		ObjectDatabaseManager::instance()->commitLocalTransaction();
	}

public:
	DaysPlayed() : Logger("DaysPlayed") {
	}

	/**
	 * The account is playing now: counts today if it isn't counted yet, then returns the days played.
	 * calendarAge seeds an account seen for the first time (today included in it).
	 */
	uint32 notePlaying(uint32 accountID, uint32 calendarAge) {
		Locker locker(&mutex);
		startLocked();

		if (database == nullptr)
			return calendarAge;

		uint32 today = (uint32)(time(0) / 86400);
		uint64 value = read(accountID);
		uint32 days = (uint32)(value >> 32);
		uint32 lastDay = (uint32)(value & 0xFFFFFFFFULL);

		if (value == 0) {
			days = calendarAge;
			lastDay = today;
		} else if (today > lastDay) {
			++days;              // one step per day played; a clock moved back counts nothing
			lastDay = today;
		} else {
			return days;
		}

		write(accountID, ((uint64)days << 32) | lastDay);
		return days;
	}
};

#endif /* DAYSPLAYED_H_ */
