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
