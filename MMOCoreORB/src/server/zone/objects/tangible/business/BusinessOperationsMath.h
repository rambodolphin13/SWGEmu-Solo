/*
 * BusinessOperationsMath.h
 *
 * Solo: the pure arithmetic of the businesses v2 operations pass (docs/businesses/BUSINESS-V2.md), kept apart from
 * objects and locks so the unit tests (tests/BusinessOperationsTest.cpp) can check every offline-time rule.
 */

#ifndef BUSINESSOPERATIONSMATH_H_
#define BUSINESSOPERATIONSMATH_H_

#include "system/platform.h"

namespace BusinessOperationsMath {
	enum ClockCase {
		CLOCK_FIRST = 0,  // the business's clock was never started: start it, count nothing
		CLOCK_BACK,       // the clock went back: count nothing, restart it
		CLOCK_NORMAL,
		CLOCK_JUMP        // a forward jump over the limit while running: treated as a stop
	};

	struct Times {
		int clockCase = CLOCK_FIRST;
		uint64 running = 0;      // seconds the server ran since the last pass (upkeep counts these)
		uint64 down = 0;         // seconds the server was stopped (upkeep frozen)
		uint64 incomeSeconds = 0; // running + downtime capped at the catch-up limit
	};

	/**
	 * last: the business's last pass (0 = never), boot: when this server process started, now: wall clock.
	 * Policy (OFFLINE-TIME-POLICY.md, owner's answers 2026-12-10): costs freeze while stopped; earnings for a stop
	 * are capped at catchUpHours; clock back = nothing; forward jump over jumpDays while running = a stop.
	 */
	inline Times computeTimes(uint64 last, uint64 boot, uint64 now, uint64 catchUpHours, uint64 jumpDays) {
		Times t;

		if (last == 0) {
			t.clockCase = CLOCK_FIRST;
			return t;
		}

		if (now <= last) {
			t.clockCase = CLOCK_BACK;
			return t;
		}

		t.clockCase = CLOCK_NORMAL;

		uint64 runStart = last > boot ? last : boot;
		t.running = now > runStart ? now - runStart : 0;
		t.down = boot > last ? boot - last : 0;

		if (t.running > jumpDays * 86400) {
			t.down += t.running;
			t.running = 0;
			t.clockCase = CLOCK_JUMP;
		}

		uint64 cap = catchUpHours * 3600;
		t.incomeSeconds = t.running + (t.down > cap ? cap : t.down);

		return t;
	}

	/**
	 * Codex review 2026-12-12: computeTimes() above guesses the stop as "boot minus the last pass", so a pass at 12:00,
	 * a stop at 12:55 and a boot at 13:00 counted only the 2 minutes after boot as running time. This version takes
	 * the stopped time the server's downtime clock (managers/offline/DowntimeClock) recorded since this business last
	 * looked: everything else between the last pass and now is running time. Forward jumps over the clock's limit are
	 * already counted as downtime by the clock.
	 */
	inline Times computeTimesFromClock(uint64 last, uint64 now, uint64 downOwed, uint64 catchUpHours) {
		Times t;

		if (last == 0) {
			t.clockCase = CLOCK_FIRST;
			return t;
		}

		if (now < last) {
			t.clockCase = CLOCK_BACK;
			return t;
		}

		t.clockCase = CLOCK_NORMAL;

		uint64 elapsed = now - last;
		t.down = downOwed < elapsed ? downOwed : elapsed;
		t.running = elapsed - t.down;

		uint64 cap = catchUpHours * 3600;
		t.incomeSeconds = t.running + (t.down > cap ? cap : t.down);

		return t;
	}

	/**
	 * Owner 2026-12-18 (docs/offline/OFFLINE-POLICY.md, decision 1): hours a stop catches up pay their running costs,
	 * so a stop never earns more than the same hours of running would. Upkeep covers the running time, plus the
	 * caught-up downtime when the business earns from it (income or production). A business that earns nothing from
	 * a stop pays nothing for it (costs freeze while the server is stopped).
	 */
	inline uint64 upkeepSeconds(uint64 running, uint64 incomeSeconds, bool earnsFromDowntime) {
		if (!earnsFromDowntime || incomeSeconds <= running)
			return running;

		return incomeSeconds;
	}

	/**
	 * Decision 1, continued: a business only catches up hours it can pay for. When the treasury can't cover the
	 * upkeep for running + caught-up time, it catches up nothing (that pass counts running time only).
	 */
	inline bool canPayCatchUp(uint64 weeklyUpkeep, uint64 upkeepSeconds, uint64 treasury) {
		return weeklyUpkeep * upkeepSeconds / 604800ULL <= treasury;
	}

	/** SWG-139: a business overdue when the pass starts catches nothing up ("Catch up nothing", owner 2026-12-18), so
	 *  its income time is its running time. */
	inline uint64 incomeTime(uint64 running, uint64 incomeSeconds, bool overdue) {
		return overdue && incomeSeconds > running ? running : incomeSeconds;
	}

	/** Whole units for `seconds` at `perPeriod` per `periodSeconds`; fractions carry (x1000) to the next pass. */
	inline uint64 prorate(uint64 perPeriod, uint64 seconds, uint64 periodSeconds, uint64 carryInMilli, uint64& carryOutMilli) {
		uint64 milli = perPeriod * 1000ULL * seconds / periodSeconds + carryInMilli;
		carryOutMilli = milli % 1000;
		return milli / 1000;
	}

	/** Fractional rate version (patrons an hour). */
	inline uint64 prorateRate(double perHour, uint64 seconds, uint64 carryInMilli, uint64& carryOutMilli) {
		uint64 milli = (uint64)(perHour * 1000.0 * (double)seconds / 3600.0) + carryInMilli;
		carryOutMilli = milli % 1000;
		return milli / 1000;
	}

	/**
	 * Most a pass may earn. A pass covering under a day may earn what is left of today's cap; a catch-up pass covering
	 * more than a day may earn the cap for each day it covers. dailyCap 0 = no cap.
	 */
	inline uint64 incomeAllowed(uint64 dailyCap, uint64 incomeSeconds, uint64 earnedToday) {
		if (dailyCap == 0)
			return (uint64)-1;

		if (incomeSeconds > 86400)
			return dailyCap * incomeSeconds / 86400;

		return dailyCap > earnedToday ? dailyCap - earnedToday : 0;
	}
}

#endif /* BUSINESSOPERATIONSMATH_H_ */
