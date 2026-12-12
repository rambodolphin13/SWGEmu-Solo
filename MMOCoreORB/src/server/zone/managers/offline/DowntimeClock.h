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

class DowntimeClock : public Singleton<DowntimeClock>, public Logger, public Object {
	Mutex mutex;
	bool started = false;
	uint64 lastRunning = 0;
	uint64 totalDowntime = 0;
	LocalDatabase* database = nullptr;

	void startLocked();
	uint64 readValue(uint64 key);
	void writeValues();
	void scheduleBeat();

public:
	static const int BEAT_SECONDS = 60;
	static const uint64 JUMP_SECONDS = 7 * 24 * 3600;   // owner, 2026-12-10: a forward jump over 7 days is a stop

	DowntimeClock();

	// Seconds the server has been stopped in total. The first call (during startup) measures this stop.
	uint64 getTotalDowntime();

	void beat();

	uint64 getLastRunning() {
		Locker locker(&mutex);
		return lastRunning;
	}
};

#endif /* DOWNTIMECLOCK_H_ */
