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
	bool settingsRead = false;
	int catchUpHours = DowntimeMath::DEFAULT_CATCH_UP_HOURS;
	int clockJumpDays = DowntimeMath::DEFAULT_CLOCK_JUMP_DAYS;

	void readSettings();
	DowntimeMath::Running running;
	LocalDatabase* database = nullptr;

	void startLocked();
	uint64 readValue(uint64 key);
	void writeValues();
	void writeValue(uint64 key, uint64 value);
	void scheduleBeat();

public:
	static const int BEAT_SECONDS = 60;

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

	// Goal 11 decision 4 (owner 2026-12-18): the two owner numbers, read once from config.lua Core3.Offline
	// (CatchUpHours, default 48; ClockJumpDays, default 7). Harvesters, generators and businesses use these.
	uint64 getCatchUpSeconds();   // the most of one stop that output and income catch up
	uint64 getJumpSeconds();      // a forward clock jump over this while running counts as a stop
	int getCatchUpHours();
	int getClockJumpDays();

	uint64 getLastRunning() {
		Locker locker(&mutex);
		return running.lastRunning;
	}
};

#endif /* DOWNTIMECLOCK_H_ */
