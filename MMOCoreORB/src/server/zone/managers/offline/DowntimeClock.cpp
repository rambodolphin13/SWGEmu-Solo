/*
 * DowntimeClock.cpp
 *
 * Solo (GOALS.md goal 11): see DowntimeClock.h.
 */

#include "DowntimeClock.h"
#include "DowntimeMath.h"

namespace {
	const uint64 KEY_LAST_RUNNING = 1;
	const uint64 KEY_TOTAL_DOWNTIME = 2;

	String formatSeconds(uint64 s) {
		StringBuffer buf;
		buf << (s / 3600) << " h " << ((s % 3600) / 60) << " min";
		return buf.toString();
	}
}

DowntimeClock::DowntimeClock() : Logger("DowntimeClock") {
}

uint64 DowntimeClock::readValue(uint64 key) {
	ObjectOutputStream keyStream;
	TypeInfo<uint64>::toBinaryStream(&key, &keyStream);

	ObjectInputStream data;
	uint64 value = 0;

	if (database->getData(&keyStream, &data) == 0)
		TypeInfo<uint64>::parseFromBinaryStream(&value, &data);

	return value;
}

void DowntimeClock::writeValues() {
	uint64 keys[2] = { KEY_LAST_RUNNING, KEY_TOTAL_DOWNTIME };
	uint64 values[2] = { lastRunning, totalDowntime };

	for (int i = 0; i < 2; ++i) {
		ObjectOutputStream* key = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&keys[i], key);

		ObjectOutputStream* data = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&values[i], data);

		database->putData(key, data);
	}

	ObjectDatabaseManager::instance()->commitLocalTransaction();
}

void DowntimeClock::startLocked() {
	if (started)
		return;

	started = true;
	database = ObjectDatabaseManager::instance()->loadLocalDatabase("solo_clock", true);

	if (database == nullptr) {
		error() << "could not open the solo_clock database: downtime is not tracked this run";
		return;
	}

	uint64 now = time(0);
	uint64 last = readValue(KEY_LAST_RUNNING);
	totalDowntime = readValue(KEY_TOTAL_DOWNTIME);

	DowntimeMath::Boot boot = DowntimeMath::onBoot(last, now);

	if (boot.clockCase == DowntimeMath::FIRST) {
		info(true) << "first run with the downtime clock: nothing to count";
	} else if (boot.clockCase == DowntimeMath::BACK) {
		warning() << "the clock is " << formatSeconds(last - now) << " behind the last time the server ran: counting no downtime";
	} else {
		totalDowntime += boot.down;
		info(true) << "the server was stopped " << formatSeconds(boot.down) << "; maintenance is not charged for it (total stopped time "
			<< formatSeconds(totalDowntime) << ")";
	}

	lastRunning = now;
	writeValues();
	scheduleBeat();
}

uint64 DowntimeClock::getTotalDowntime() {
	Locker locker(&mutex);
	startLocked();
	return totalDowntime;
}

void DowntimeClock::scheduleBeat() {
	Core::getTaskManager()->scheduleTask([] () {
		DowntimeClock::instance()->beat();
	}, "DowntimeClockBeat", BEAT_SECONDS * 1000);
}

void DowntimeClock::beat() {
	Locker locker(&mutex);

	if (database == nullptr)
		return;

	uint64 now = time(0);

	if (now < lastRunning) {
		warning() << "the clock moved back " << formatSeconds(lastRunning - now) << " while running";
	} else {
		uint64 jump = DowntimeMath::onBeat(lastRunning, now, JUMP_SECONDS);

		if (jump > 0) {
			totalDowntime += jump;
			warning() << "the clock jumped forward " << formatSeconds(jump) << " while running: treated as a stop (total stopped time "
				<< formatSeconds(totalDowntime) << ")";
		}
	}

	lastRunning = now;
	writeValues();
	scheduleBeat();
}
