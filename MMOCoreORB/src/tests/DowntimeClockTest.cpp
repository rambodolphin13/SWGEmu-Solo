/*
 * DowntimeClockTest.cpp
 *
 * Solo (GOALS.md goal 11): the server downtime clock's arithmetic (server/zone/managers/offline/DowntimeMath.h).
 */

#include "gtest/gtest.h"
#include "server/zone/managers/offline/DowntimeMath.h"

using namespace DowntimeMath;

static const uint64_t T = 1800000000ULL;   // some time in 2027
static const uint64_t JUMP = 7 * 24 * 3600ULL;

TEST(DowntimeClock, FirstBootCountsNothing) {
	Boot b = onBoot(0, T);
	EXPECT_EQ(b.clockCase, FIRST);
	EXPECT_EQ(b.down, 0u);
}

TEST(DowntimeClock, NormalBootCountsTheStop) {
	Boot b = onBoot(T, T + 3 * 86400);
	EXPECT_EQ(b.clockCase, NORMAL);
	EXPECT_EQ(b.down, 3 * 86400u);
}

TEST(DowntimeClock, ClockBackCountsNothing) {
	Boot b = onBoot(T, T - 3600);
	EXPECT_EQ(b.clockCase, BACK);
	EXPECT_EQ(b.down, 0u);
}

TEST(DowntimeClock, BeatIgnoresNormalGapsAndCountsBigJumps) {
	EXPECT_EQ(onBeat(T, T + 60, JUMP), 0u);
	EXPECT_EQ(onBeat(T, T + 6 * 86400, JUMP), 0u);       // a sleeping PC under 7 days: still "running"
	EXPECT_EQ(onBeat(T, T + 8 * 86400, JUMP), 8 * 86400u);
	EXPECT_EQ(onBeat(T, T - 600, JUMP), 0u);
	EXPECT_EQ(onBeat(0, T, JUMP), 0u);
}

TEST(DowntimeClock, UnsyncedStructureOnlySyncs) {
	Shift s = shiftFor(T - 86400, T, UNSYNCED, 5000);
	EXPECT_EQ(s.applied, 5000u);
	EXPECT_EQ(s.seconds, 0u);
}

TEST(DowntimeClock, StructureAbsorbsTheNewDowntime) {
	Shift s = shiftFor(T - 4 * 86400, T, 1000, 1000 + 3 * 86400);
	EXPECT_EQ(s.applied, 1000 + 3 * 86400u);
	EXPECT_EQ(s.seconds, 3 * 86400u);
}

TEST(DowntimeClock, ShiftNeverPassesNow) {
	// Charged 1 h ago, but 3 days of downtime are owed: only 1 h can move (nothing is credited back).
	Shift s = shiftFor(T - 3600, T, 0, 3 * 86400);
	EXPECT_EQ(s.seconds, 3600u);
	EXPECT_EQ(s.applied, 3 * 86400u);
}

TEST(DowntimeClock, AlreadySyncedOrAheadMovesNothing) {
	EXPECT_EQ(shiftFor(T - 3600, T, 7200, 7200).seconds, 0u);
	Shift s = shiftFor(T - 3600, T, 9000, 7200);         // e.g. the clock table was restored from an older backup
	EXPECT_EQ(s.seconds, 0u);
	EXPECT_EQ(s.applied, 7200u);
}

// Review 2026-12-12, case 1: a clock behind the last billed time bills nothing, and the kept timestamp means the
// time is billed once when the clock catches up. Two updates at -1 h, back to the start, then +1 h.
TEST(DowntimeClock, BackwardsClockBillsNothingAndNeverTwice) {
	int64_t billedAt = (int64_t)T;      // last billed
	uint64_t billed = 0;

	const int64_t steps[] = { (int64_t)T - 3600, (int64_t)T - 3600, (int64_t)T, (int64_t)T + 3600 };

	for (int64_t now : steps) {
		uint64_t s = billable(billedAt, now);
		billed += s;

		if (s > 0)
			billedAt = now;               // callers move the timestamp only when they bill
	}

	EXPECT_EQ(billed, 3600u);
	EXPECT_EQ(billable((int64_t)T, (int64_t)T - 1), 0u);
	EXPECT_EQ(billable((int64_t)T, (int64_t)T + 60), 60u);
}

// Review 2026-12-12, case 2: an 8-day jump while running. One structure updates before the next heartbeat, another
// after it: both absorb the same downtime, and the total only grows once.
TEST(DowntimeClock, JumpCountsOnceWhetherReadBeforeOrAfterTheBeat) {
	Running clock;
	clock.lastRunning = T;
	clock.total = 1000;

	const uint64_t now = T + 8 * 86400;

	// Structure A reads the clock before the heartbeat.
	EXPECT_TRUE(clock.sample(now, JUMP, false));
	uint64_t totalA = clock.total;
	Shift a = shiftFor(T - 60, now, 1000, totalA);

	// The heartbeat a moment later adds nothing more.
	clock.sample(now + 30, JUMP, true);
	EXPECT_EQ(clock.total, totalA);

	// Structure B reads after the beat.
	EXPECT_FALSE(clock.sample(now + 31, JUMP, false));
	Shift b = shiftFor(T - 60, now + 31, 1000, clock.total);

	EXPECT_EQ(totalA, 1000 + 8 * 86400u);
	EXPECT_EQ(a.seconds, 8 * 86400u);
	EXPECT_EQ(b.seconds, 8 * 86400u);
}

TEST(DowntimeClock, ReaderLeavesOrdinaryGapsToTheBeat) {
	Running clock;
	clock.lastRunning = T;

	EXPECT_FALSE(clock.sample(T + 45, JUMP, false));
	EXPECT_EQ(clock.lastRunning, T);
	EXPECT_EQ(clock.total, 0u);

	EXPECT_TRUE(clock.sample(T + 60, JUMP, true));
	EXPECT_EQ(clock.lastRunning, T + 60);
	EXPECT_EQ(clock.total, 0u);
}

// Rule 4 (48 h cap) and decision 1 (owner 2026-12-18): the caught-up part of a stop is billed, the rest is free.
TEST(DowntimeClock, CatchUpSplitsAStopAtTheCap) {
	const uint64_t CAP = 48 * 3600;

	CatchUp longStop = catchUp(72 * 3600, CAP);
	EXPECT_EQ(longStop.earned, CAP);
	EXPECT_EQ(longStop.skipped, 24 * 3600u);

	CatchUp shortStop = catchUp(10 * 3600, CAP);
	EXPECT_EQ(shortStop.earned, 10 * 3600u);
	EXPECT_EQ(shortStop.skipped, 0u);

	CatchUp none = catchUp(0, CAP);
	EXPECT_EQ(none.earned, 0u);
	EXPECT_EQ(none.skipped, 0u);
}

// Offline decision 3 (owner 2026-12-18): paid bank days pause while the server is stopped.
TEST(DowntimeClock, PaidTimePausesForUnabsorbedDowntime) {
	Pause stop = pauseFor(1000, 1000 + 3 * 86400);
	EXPECT_EQ(stop.seconds, 3u * 86400);
	EXPECT_EQ(stop.applied, 1000u + 3 * 86400);

	Pause again = pauseFor(stop.applied, stop.applied);
	EXPECT_EQ(again.seconds, 0u);

	Pause fresh = pauseFor(UNSYNCED, 5000);
	EXPECT_EQ(fresh.seconds, 0u);
	EXPECT_EQ(fresh.applied, 5000u);

	Pause olderClock = pauseFor(9000, 5000);
	EXPECT_EQ(olderClock.seconds, 0u);
	EXPECT_EQ(olderClock.applied, 5000u);
}

// SWG-141 (2026-12-18): an account whose paid time ran out while the server was running, with no terminal use before a
// stop, must still renew afterwards. The pause adds only the stop; the running time after expiry still counts.
TEST(DowntimeClock, PaidTimeThatRanOutBeforeAStopStaysExpired) {
	const uint64_t DAY = 86400;
	const uint64_t bought = 1000000000, absorbed = 5000;   // wall time of purchase, clock total then
	const uint64_t paidUntil = bought + 30 * DAY;

	uint64_t stopStart = paidUntil + 3600;                    // expired an hour before the stop, no terminal use
	uint64_t stop = 10 * DAY;
	uint64_t now = stopStart + stop + 60;                     // first terminal use a minute after the restart

	Pause p = pauseFor(absorbed, absorbed + stop);
	EXPECT_EQ(p.seconds, stop);
	EXPECT_LT(paidUntil + p.seconds, now);                    // still expired: renews (or lapses)

	// Several stops, the last one after expiry: still expired.
	Pause two = pauseFor(absorbed, absorbed + 2 * DAY + stop);
	uint64_t nowTwo = now + 2 * DAY;                          // the earlier 2-day stop also pushed every wall time on
	EXPECT_LT(paidUntil + two.seconds, nowTwo);

	// Paid an hour more when the stop began: that hour is kept, and only that hour.
	uint64_t paidLonger = stopStart + 3600;
	EXPECT_EQ(paidLonger + p.seconds - now, 3600u - 60u);
}

// Offline decision 4 (owner 2026-12-18): config.lua Core3.Offline CatchUpHours / ClockJumpDays.
TEST(DowntimeClock, OfflineSettingsAndTheirLimits) {
	EXPECT_EQ(catchUpSeconds(DEFAULT_CATCH_UP_HOURS), 48u * 3600);
	EXPECT_EQ(jumpSeconds(DEFAULT_CLOCK_JUMP_DAYS), 7u * 24 * 3600);
	EXPECT_EQ(catchUpSeconds(24), 24u * 3600);
	EXPECT_EQ(catchUpSeconds(0), 0u);
	EXPECT_EQ(catchUpSeconds(-5), 0u);
	EXPECT_EQ(jumpSeconds(0), 24u * 3600);
	EXPECT_EQ(jumpSeconds(-3), 24u * 3600);

	// A 24 h setting halves a 48 h stop's catch-up.
	CatchUp c = catchUp(48 * 3600, catchUpSeconds(24));
	EXPECT_EQ(c.earned, 24u * 3600);
	EXPECT_EQ(c.skipped, 24u * 3600);
}
