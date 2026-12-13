/*
 * DowntimeClock.h
 *
 * Solo (GOALS.md goal 11, docs/offline-time/OFFLINE-TIME-POLICY.md rules 1 and 11): how long the server has been
 * stopped, in total, since this clock started. Structures move their maintenance clock forward by the downtime
 * they have not absorbed yet, so a stopped server costs no maintenance.
 *
 * Kept in its own local database ("solo_clock"), which is ready before the zones load player structures (questdata
 * is not loaded until later). A heartbeat writes "last seen running" every minute.
 */

#ifndef DOWNTIMECLOCK_H_
#define DOWNTIMECLOCK_H_

#include "engine/engine.h"
#include "DowntimeMath.h"

class DowntimeClock : public Singleton<DowntimeClock>, public Logger, public Object {
	Mutex mutex;
	bool started = false;
	DowntimeMath::Running running;
	LocalDatabase* database = nullptr;

	void startLocked();
	uint64 readValue(uint64 key);
	void writeValues();
	void writeValue(uint64 key, uint64 value);
	void scheduleBeat();

public:
	static const int BEAT_SECONDS = 60;
	static const uint64 JUMP_SECONDS = 7 * 24 * 3600;   // owner, 2026-12-10: a forward jump over 7 days is a stop

	DowntimeClock();

	// Keys for whole systems that absorb downtime at once (takeDowntime).
	static const uint64 KEY_LISTINGS = 100;   // bazaar and vendor listings (rules 3 and 8)

	// Seconds the server has been stopped in total. The first call (during startup) measures this stop.
	uint64 getTotalDowntime();

	// False when the solo_clock database could not be opened this run. Callers then leave their own "downtime
	// absorbed" values alone (review 2026-12-13): resetting them to the run's total of 0 would make every structure
	// count all earlier stops as owed again on the next run, and skip maintenance for the time since its last bill.
	bool isTracking();

	// For a whole system (all listings, say) rather than one object: the downtime it has not absorbed yet, which is
	// then marked absorbed (saved under `key`). The first call for a key only syncs and returns 0.
	uint64 takeDowntime(uint64 key);

	void beat();

	uint64 getLastRunning() {
		Locker locker(&mutex);
		return running.lastRunning;
	}
};

#endif /* DOWNTIMECLOCK_H_ */
