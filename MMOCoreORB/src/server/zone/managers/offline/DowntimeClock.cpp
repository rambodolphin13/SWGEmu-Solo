/*
 * DowntimeClock.cpp
 *
 * Solo (GOALS.md goal 11): see DowntimeClock.h.
 */

#include "DowntimeClock.h"
#include "DowntimeMath.h"
#include "conf/ConfigManager.h"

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

void DowntimeClock::readSettings() {
	if (settingsRead)
		return;

	settingsRead = true;
	ConfigManager* config = ConfigManager::instance();
	catchUpHours = Math::max(0, config->getInt("Core3.Offline.CatchUpHours", DowntimeMath::DEFAULT_CATCH_UP_HOURS));
	clockJumpDays = Math::max(1, config->getInt("Core3.Offline.ClockJumpDays", DowntimeMath::DEFAULT_CLOCK_JUMP_DAYS));
}

uint64 DowntimeClock::getCatchUpSeconds() {
	Locker locker(&mutex);
	readSettings();
	return DowntimeMath::catchUpSeconds(catchUpHours);
}

uint64 DowntimeClock::getJumpSeconds() {
	Locker locker(&mutex);
	readSettings();
	return DowntimeMath::jumpSeconds(clockJumpDays);
}

int DowntimeClock::getCatchUpHours() {
	Locker locker(&mutex);
	readSettings();
	return catchUpHours;
}

int DowntimeClock::getClockJumpDays() {
	Locker locker(&mutex);
	readSettings();
	return clockJumpDays;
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
	uint64 values[2] = { running.lastRunning, running.total };

	for (int i = 0; i < 2; ++i) {
		ObjectOutputStream* key = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&keys[i], key);

		ObjectOutputStream* data = new ObjectOutputStream();
		TypeInfo<uint64>::toBinaryStream(&values[i], data);

		database->putData(key, data);
	}

	ObjectDatabaseManager::instance()->commitLocalTransaction();
}

void DowntimeClock::writeValue(uint64 key, uint64 value) {
	ObjectOutputStream* keyStream = new ObjectOutputStream();
	TypeInfo<uint64>::toBinaryStream(&key, keyStream);

	ObjectOutputStream* data = new ObjectOutputStream();
	TypeInfo<uint64>::toBinaryStream(&value, data);

	database->putData(keyStream, data);
	ObjectDatabaseManager::instance()->commitLocalTransaction();
}

uint64 DowntimeClock::takeDowntime(uint64 key) {
	uint64 total = getTotalDowntime();   // counts a pending forward jump first

	Locker locker(&mutex);

	if (database == nullptr)
		return 0;

	uint64 stored = readValue(key);      // absorbed + 1; 0 = never synced
	uint64 owed = stored == 0 ? 0 : (total + 1 > stored ? total + 1 - stored : 0);

	if (stored != total + 1)
		writeValue(key, total + 1);

	return owed;
}

void DowntimeClock::startLocked() {
	if (started)
		return;

	started = true;
	readSettings();
	info(true) << "settings: catch-up " << catchUpHours << " h per stop, a forward clock jump over " << clockJumpDays
		<< " days while running is a stop (config.lua Core3.Offline)";
	database = ObjectDatabaseManager::instance()->loadLocalDatabase("solo_clock", true);

	if (database == nullptr) {
		error() << "could not open the solo_clock database: downtime is not tracked this run";
		return;
	}

	uint64 now = time(0);
	uint64 last = readValue(KEY_LAST_RUNNING);
	running.total = readValue(KEY_TOTAL_DOWNTIME);

	DowntimeMath::Boot boot = DowntimeMath::onBoot(last, now);

	if (boot.clockCase == DowntimeMath::FIRST) {
		info(true) << "first run with the downtime clock: nothing to count";
	} else if (boot.clockCase == DowntimeMath::BACK) {
		warning() << "the clock is " << formatSeconds(last - now) << " behind the last time the server ran: counting no downtime";
	} else {
		running.total += boot.down;
		info(true) << "the server was stopped " << formatSeconds(boot.down) << "; caught-up hours (at most " << catchUpHours
			<< " h) pay their running costs, the rest is free (total stopped time "
			<< formatSeconds(running.total) << ")";
	}

	running.lastRunning = now;
	writeValues();
	scheduleBeat();
}

uint64 DowntimeClock::getTotalDowntime() {
	Locker locker(&mutex);
	startLocked();

	if (database == nullptr)
		return running.total;

	// Review 2026-12-12: count a forward jump the moment anything reads the clock, not at the next heartbeat, so the
	// structure that updates first is not billed the whole jump and every caller sees the same total.
	uint64 totalBefore = running.total;

	if (running.sample(time(0), DowntimeMath::jumpSeconds(clockJumpDays), false)) {
		warning() << "the clock jumped forward " << formatSeconds(running.total - totalBefore) << " while running: treated as a stop (total stopped time "
			<< formatSeconds(running.total) << ")";
		writeValues();
	}

	return running.total;
}

bool DowntimeClock::isTracking() {
	Locker locker(&mutex);
	startLocked();
	return database != nullptr;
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
	uint64 totalBefore = running.total;

	if (now < running.lastRunning)
		warning() << "the clock moved back " << formatSeconds(running.lastRunning - now) << " while running";

	running.sample(now, DowntimeMath::jumpSeconds(clockJumpDays), true);

	if (running.total > totalBefore) {
		warning() << "the clock jumped forward " << formatSeconds(running.total - totalBefore) << " while running: treated as a stop (total stopped time "
			<< formatSeconds(running.total) << ")";
	}

	writeValues();
	scheduleBeat();
}
