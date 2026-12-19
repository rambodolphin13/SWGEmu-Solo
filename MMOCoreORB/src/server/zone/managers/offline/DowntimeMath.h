/*
 * DowntimeMath.h
 *
 * Solo (GOALS.md goal 11, docs/offline-time/OFFLINE-TIME-POLICY.md): the arithmetic of the server downtime clock,
 * kept free of engine types so the unit tests can check it. DowntimeClock does the storage and logging.
 */

#ifndef DOWNTIMEMATH_H_
#define DOWNTIMEMATH_H_

#include <cstdint>

namespace DowntimeMath {
	enum Case { FIRST = 0, BACK = 1, NORMAL = 2 };

	struct Boot {
		int clockCase = FIRST;
		uint64_t down = 0;     // seconds the server was stopped
	};

	// lastRunning: last heartbeat of the previous run (0 = never recorded). A clock that moved back counts nothing.
	inline Boot onBoot(uint64_t lastRunning, uint64_t now) {
		Boot b;

		if (lastRunning == 0) {
			b.clockCase = FIRST;
		} else if (now < lastRunning) {
			b.clockCase = BACK;
		} else {
			b.clockCase = NORMAL;
			b.down = now - lastRunning;
		}

		return b;
	}

	// A heartbeat while running. The policy's clock guard: a forward jump of more than jumpSeconds between beats is
	// treated as a stop (all of the gap counts as downtime); a smaller gap, or a clock that moved back, adds nothing.
	inline uint64_t onBeat(uint64_t lastRunning, uint64_t now, uint64_t jumpSeconds) {
		if (lastRunning == 0 || now <= lastRunning)
			return 0;

		uint64_t gap = now - lastRunning;
		return gap > jumpSeconds ? gap : 0;
	}

	// The running clock: last time it was seen running and the total stopped time so far. sample() is called by the
	// heartbeat and by every reader before it hands out the total, so a forward jump over jumpSeconds counts the
	// moment anything looks at the clock, once, and every structure sees the same total (review 2026-12-12: a jump
	// used to wait for the next heartbeat, so a structure updating first was billed the whole jump).
	struct Running {
		uint64_t lastRunning = 0;
		uint64_t total = 0;

		// Returns true when the state changed and should be saved. `beat` also moves lastRunning on ordinary gaps
		// (and back, if the clock moved back); a reader only moves it when it consumes a jump.
		bool sample(uint64_t now, uint64_t jumpSeconds, bool beat) {
			uint64_t jump = onBeat(lastRunning, now, jumpSeconds);

			if (jump > 0) {
				total += jump;
				lastRunning = now;
				return true;
			}

			if (beat) {
				lastRunning = now;
				return true;
			}

			return false;
		}
	};

	// Seconds of maintenance or power to bill between the last billed time and now. A clock that is behind the last
	// billed time bills nothing (it used to bill a negative amount, which added credits); the caller then keeps its
	// timestamp, so time already billed is not billed again when the clock catches up.
	inline uint64_t billable(int64_t lastBilled, int64_t now) {
		return now > lastBilled ? (uint64_t)(now - lastBilled) : 0;
	}

	const uint64_t UNSYNCED = ~(uint64_t)0;

	struct Shift {
		uint64_t applied = 0;    // the structure's new "downtime already absorbed" value
		uint64_t seconds = 0;    // how far to move its maintenance clock forward
	};

	// A structure that has absorbed `applied` seconds of the total moves its maintenance clock forward by the rest,
	// never past now. Unsynced (new, or saved before this existed) and out-of-range values just sync, moving nothing.
	inline Shift shiftFor(uint64_t lastMaintenance, uint64_t now, uint64_t applied, uint64_t total) {
		Shift s;
		s.applied = total;

		if (applied == UNSYNCED || applied >= total)
			return s;

		uint64_t owed = total - applied;
		uint64_t room = now > lastMaintenance ? now - lastMaintenance : 0;
		s.seconds = owed < room ? owed : room;
		return s;
	}

	// Decision 4 (owner 2026-12-18): one setting each, config.lua Core3.Offline. Defaults are the owner's numbers of
	// 2026-12-10; a negative catch-up means none, a jump limit under one day means one day.
	const int DEFAULT_CATCH_UP_HOURS = 48;
	const int DEFAULT_CLOCK_JUMP_DAYS = 7;

	inline uint64_t catchUpSeconds(int hours) {
		return hours > 0 ? (uint64_t)hours * 3600 : 0;
	}

	inline uint64_t jumpSeconds(int days) {
		return (uint64_t)(days > 1 ? days : 1) * 24 * 3600;
	}

	struct Pause {
		uint64_t applied = 0;    // the account's new "downtime already absorbed" value
		uint64_t seconds = 0;    // how far its paid-until time moves on
	};

	// Decision 3 (owner 2026-12-18): paid time (a bank tier's 30 days) pauses while the server is stopped. An account
	// that has absorbed `applied` seconds of the total moves its paid-until time on by the rest. Unsynced (bought
	// before this existed) and out-of-range values (an older clock database) just sync, moving nothing.
	inline Pause pauseFor(uint64_t applied, uint64_t total) {
		Pause p;
		p.applied = total;

		if (applied == UNSYNCED || applied >= total)
			return p;

		p.seconds = total - applied;
		return p;
	}

	struct CatchUp {
		uint64_t earned = 0;     // downtime the hopper catches up (at most the cap)
		uint64_t skipped = 0;    // the rest of the stop, which produces nothing
	};

	// Rule 4 (owner 2026-12-10): a stop catches up at most `cap` seconds of work. Decision 1 (owner 2026-12-18): the
	// caught-up seconds pay their maintenance and power, the skipped rest costs nothing (see InstallationObject).
	inline CatchUp catchUp(uint64_t downtime, uint64_t cap) {
		CatchUp c;
		c.earned = downtime < cap ? downtime : cap;
		c.skipped = downtime - c.earned;
		return c;
	}
}

#endif /* DOWNTIMEMATH_H_ */
