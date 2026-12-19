/*
 * BusinessOperationsTest.cpp
 *
 * Solo (goal 5, docs/businesses/BUSINESS-V2.md): the businesses v2 operations pass must follow the owner-approved
 * offline-time policy: costs freeze while the server is stopped, earnings for a stop are capped at 48 h, a clock
 * moved back counts nothing, a forward jump over 7 days while running is treated as a stop, fractions carry over,
 * and daily caps hold.
 */

#include "gtest/gtest.h"

#include "server/zone/objects/tangible/business/BusinessOperationsMath.h"

using namespace BusinessOperationsMath;

static const uint64 H = 3600;
static const uint64 D = 86400;
static const uint64 T0 = 1800000000ULL; // an arbitrary wall-clock time

TEST(BusinessOperationsTest, FirstPassStartsTheClock) {
	Times t = computeTimes(0, T0, T0 + 5 * H, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_FIRST);
	EXPECT_EQ(t.running, 0u);
	EXPECT_EQ(t.incomeSeconds, 0u);
}

TEST(BusinessOperationsTest, NormalHourWhileRunning) {
	// Server up since T0, last pass at T0 + 1 h, now T0 + 2 h.
	Times t = computeTimes(T0 + H, T0, T0 + 2 * H, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_NORMAL);
	EXPECT_EQ(t.running, H);
	EXPECT_EQ(t.down, 0u);
	EXPECT_EQ(t.incomeSeconds, H);
}

TEST(BusinessOperationsTest, ShortStopFreezesUpkeepButEarns) {
	// Last pass at T0, server stopped 10 h later... restarted at T0 + 10 h, now 30 min after the start.
	uint64 boot = T0 + 10 * H;
	Times t = computeTimes(T0, boot, boot + 1800, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_NORMAL);
	EXPECT_EQ(t.running, 1800u);       // upkeep only for the 30 min it ran
	EXPECT_EQ(t.down, 10 * H);         // the stop (and the minutes before it, which the save may have lost)
	EXPECT_EQ(t.incomeSeconds, 10 * H + 1800);
}

TEST(BusinessOperationsTest, LongStopEarningsCappedAt48Hours) {
	uint64 boot = T0 + 10 * D;
	Times t = computeTimes(T0, boot, boot + H, 48, 7);
	EXPECT_EQ(t.running, H);
	EXPECT_EQ(t.down, 10 * D);
	EXPECT_EQ(t.incomeSeconds, H + 48 * H);
}

TEST(BusinessOperationsTest, ClockBackCountsNothing) {
	Times t = computeTimes(T0 + 5 * H, T0, T0 + 2 * H, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_BACK);
	EXPECT_EQ(t.running, 0u);
	EXPECT_EQ(t.incomeSeconds, 0u);
}

TEST(BusinessOperationsTest, ForwardJumpWhileRunningIsAStop) {
	// Running since T0, last pass T0 + 1 h, then the clock jumps 30 days.
	Times t = computeTimes(T0 + H, T0, T0 + H + 30 * D, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_JUMP);
	EXPECT_EQ(t.running, 0u);          // no upkeep for the jump
	EXPECT_EQ(t.incomeSeconds, 48 * H);
}

TEST(BusinessOperationsTest, SevenDaysRunningIsNotAJump) {
	Times t = computeTimes(T0 + H, T0, T0 + H + 7 * D, 48, 7);
	EXPECT_EQ(t.clockCase, CLOCK_NORMAL);
	EXPECT_EQ(t.running, 7 * D);
}

TEST(BusinessOperationsTest, UpkeepProratesAndCarries) {
	uint64 carry = 0;
	// 10,000 a week for one hour = 59.52 -> 59 now, 0.52 carried.
	uint64 owed = prorate(10000, H, 604800, 0, carry);
	EXPECT_EQ(owed, 59u);
	EXPECT_EQ(carry, 523u);

	// 168 one-hour passes pay the full week (within a credit).
	uint64 total = 0;
	carry = 0;

	for (int i = 0; i < 168; ++i) {
		uint64 next = 0;
		total += prorate(10000, H, 604800, carry, next);
		carry = next;
	}

	EXPECT_GE(total, 9999u);
	EXPECT_LE(total, 10000u);
}

TEST(BusinessOperationsTest, PatronsProrateAndCarry) {
	uint64 carry = 0;
	// 12 an hour for 10 minutes = 2.
	EXPECT_EQ(prorateRate(12, 600, 0, carry), 2u);
	EXPECT_EQ(carry, 0u);

	// 0.5 an hour: nothing the first hour, one the second.
	uint64 c2 = 0;
	EXPECT_EQ(prorateRate(0.5, H, 0, c2), 0u);
	uint64 c3 = 0;
	EXPECT_EQ(prorateRate(0.5, H, c2, c3), 1u);
	EXPECT_EQ(c3, 0u);
}

TEST(BusinessOperationsTest, DailyCap) {
	EXPECT_EQ(incomeAllowed(7000, H, 0), 7000u);
	EXPECT_EQ(incomeAllowed(7000, H, 6500), 500u);
	EXPECT_EQ(incomeAllowed(7000, H, 9000), 0u);
	// A 48 h catch-up may earn two days' cap, whatever today shows.
	EXPECT_EQ(incomeAllowed(7000, 48 * H, 7000), 14000u);
	// No cap.
	EXPECT_EQ(incomeAllowed(0, H, 123), (uint64)-1);
}

// ---- v3 upgrade tracks

#include "server/zone/objects/tangible/business/BusinessManager.h"
#include "server/zone/objects/tangible/business/BusinessDataComponent.h"

TEST(BusinessOperationsTest, TrackMultiplier) {
	BusinessUpgradeTrack efficiency;
	efficiency.perLevel = -0.08f;
	EXPECT_FLOAT_EQ(efficiency.multiplier(0), 1.0f);
	EXPECT_NEAR(efficiency.multiplier(5), 0.6f, 1e-5);

	BusinessUpgradeTrack silly;
	silly.perLevel = -0.5f;
	EXPECT_FLOAT_EQ(silly.multiplier(5), 0.0f); // never below 0

	BusinessUpgradeTrack capacity;
	capacity.perLevel = 0.10f;
	EXPECT_NEAR(capacity.multiplier(3), 1.3f, 1e-5);
}

TEST(BusinessOperationsTest, BuildFinishesOnlyAfterItsTime) {
	BusinessDataComponent data;
	EXPECT_FALSE(data.isBuilding());
	EXPECT_EQ(data.getUpgradeLevel("efficiency"), 0);

	data.startBuild("efficiency", 1, 3600);
	EXPECT_TRUE(data.isBuilding());
	EXPECT_FALSE(data.advanceBuild(1800));
	EXPECT_EQ(data.getBuildSecondsLeft(), 1800u);
	EXPECT_EQ(data.getUpgradeLevel("efficiency"), 0);

	EXPECT_TRUE(data.advanceBuild(5000));
	EXPECT_FALSE(data.isBuilding());
	EXPECT_EQ(data.getUpgradeLevel("efficiency"), 1);
	EXPECT_FALSE(data.advanceBuild(5000)); // nothing more to do
}

TEST(BusinessOperationsTest, TierOnlyExtraLeavesLifetimeAlone) {
	BusinessDataComponent data;
	data.addToCounter("patrons_served", 100);
	data.addToTierCounterOnly("patrons_served", 30);
	EXPECT_EQ(data.getCounter("patrons_served"), 130u);
	EXPECT_EQ(data.getLifetime("patrons_served"), 100u);

	data.raiseTier();
	EXPECT_EQ(data.getCounter("patrons_served"), 0u);
	EXPECT_EQ(data.getLifetime("patrons_served"), 100u);
}

TEST(BusinessOperationsTest, UpkeepDebtAndRepayment) {
	BusinessDataComponent data;
	data.depositCredits(1000);
	EXPECT_EQ(data.chargeUpkeep(1500), 1000u);
	EXPECT_EQ(data.getTreasury(), 0u);
	EXPECT_EQ(data.getUpkeepDebt(), 500u);

	data.depositCredits(800);
	EXPECT_EQ(data.payDebtFromTreasury(), 500u);
	EXPECT_EQ(data.getUpkeepDebt(), 0u);
	EXPECT_EQ(data.getTreasury(), 300u);
	EXPECT_EQ(data.getCreditsUpkeep(), 1500u);
}

// Codex review 2026-12-12: pass at 12:00, stop at 12:55, boot at 13:00, pass at 13:02. The downtime clock recorded the
// 5-minute stop, so 57 minutes are running time (upkeep, builds) and the stop adds 5 minutes of capped income time.
TEST(BusinessOperationsTest, RestartCountsRealRunningTime) {
	uint64 noon = T0;
	Times t = computeTimesFromClock(noon, noon + 62 * 60, 5 * 60, 48);
	EXPECT_EQ(t.clockCase, CLOCK_NORMAL);
	EXPECT_EQ(t.running, 57 * 60u);
	EXPECT_EQ(t.down, 5 * 60u);
	EXPECT_EQ(t.incomeSeconds, 62 * 60u);

	// Two restarts before the next pass: the clock's total covers both stops.
	t = computeTimesFromClock(noon, noon + 2 * H, 10 * 60 + 15 * 60, 48);
	EXPECT_EQ(t.running, 2 * H - 25 * 60);
	EXPECT_EQ(t.down, 25 * 60u);
}

TEST(BusinessOperationsTest, ClockDowntimeIncomeIsCapped) {
	Times t = computeTimesFromClock(T0, T0 + 30 * D + H, 30 * D, 48);
	EXPECT_EQ(t.running, H);
	EXPECT_EQ(t.down, 30 * D);
	EXPECT_EQ(t.incomeSeconds, H + 48 * H);
}

TEST(BusinessOperationsTest, ClockDowntimeNeverExceedsElapsed) {
	// Downtime owed from before the business's last pass (e.g. founded after a stop) can't make running time negative.
	Times t = computeTimesFromClock(T0, T0 + H, 3 * H, 48);
	EXPECT_EQ(t.running, 0u);
	EXPECT_EQ(t.down, H);
}

TEST(BusinessOperationsTest, SettleThenPassAtSameTimeAddsNothing) {
	// An action settles at its own time; the hourly pass at the same second counts nothing more.
	Times t = computeTimesFromClock(T0, T0, 0, 48);
	EXPECT_EQ(t.clockCase, CLOCK_NORMAL);
	EXPECT_EQ(t.running, 0u);
	EXPECT_EQ(t.down, 0u);
	EXPECT_EQ(t.incomeSeconds, 0u);

	EXPECT_EQ(computeTimesFromClock(0, T0, 0, 48).clockCase, CLOCK_FIRST);
	EXPECT_EQ(computeTimesFromClock(T0, T0 - 1, 0, 48).clockCase, CLOCK_BACK);
}

// Codex review 2026-12-12: an upgrade bought at 12:59 after a 12:00 pass. Settling at 12:59 spends the 59 minutes on
// the old state, so the new one-hour build only gets the minute up to the 13:00 pass.
TEST(BusinessOperationsTest, UpgradeBoughtLateOnlyGetsTimeAfterPurchase) {
	BusinessDataComponent data;
	Times settle = computeTimesFromClock(T0, T0 + 59 * 60, 0, 48);
	EXPECT_EQ(settle.running, 59 * 60u);   // goes to the old state (no build yet)

	data.startBuild("capacity", 1, H);
	Times pass = computeTimesFromClock(T0 + 59 * 60, T0 + H, 0, 48);
	EXPECT_FALSE(data.advanceBuild(pass.running));
	EXPECT_EQ(data.getBuildSecondsLeft(), H - 60);
}

// Owner 2026-12-18 (docs/offline/OFFLINE-POLICY.md, decision 1): caught-up hours pay their running costs.
TEST(BusinessOperationsTest, CaughtUpHoursPayUpkeepWhenTheyEarn) {
	// 1 h running after a 72 h stop: income for 1 h + 48 h, upkeep for the same 49 h.
	Times t = computeTimesFromClock(T0, T0 + 73 * H, 72 * H, 48);
	EXPECT_EQ(t.incomeSeconds, 49 * H);
	EXPECT_EQ(upkeepSeconds(t.running, t.incomeSeconds, true), 49 * H);

	// A tier I cantina (10,000 a week) pays 2,916 for those 49 h instead of 59 for the hour it ran.
	uint64 carry = 0;
	EXPECT_EQ(prorate(10000, upkeepSeconds(t.running, t.incomeSeconds, true), 604800ULL, 0, carry), 2916u);
}

TEST(BusinessOperationsTest, StopCostsNothingWhenItEarnsNothing) {
	// A type with no income or production (or one already overdue) pays only for the time the server ran.
	Times t = computeTimesFromClock(T0, T0 + 73 * H, 72 * H, 48);
	EXPECT_EQ(upkeepSeconds(t.running, t.incomeSeconds, false), H);
	// No stop: the same either way.
	EXPECT_EQ(upkeepSeconds(2 * H, 2 * H, true), 2 * H);
}

TEST(BusinessOperationsTest, CatchUpOnlyWhenTheTreasuryCanPay) {
	// 49 h of 10,000 a week = 2,916: a treasury of 3,000 can pay, 2,000 can't (that pass then catches nothing up).
	EXPECT_TRUE(canPayCatchUp(10000, 49 * H, 3000));
	EXPECT_FALSE(canPayCatchUp(10000, 49 * H, 2000));
	EXPECT_TRUE(canPayCatchUp(0, 49 * H, 0));
}

// SWG-139: an overdue business's summary no longer says it caught up 48 h after a 72 h stop.
TEST(BusinessOperationsTest, OverdueBusinessIncomeTimeIsRunningTimeOnly) {
	const uint64 H = 3600;
	EXPECT_EQ(incomeTime(0, 48 * H, true), 0u);
	EXPECT_EQ(incomeTime(30 * 60, 30 * 60 + 48 * H, true), 30u * 60);
	EXPECT_EQ(incomeTime(30 * 60, 30 * 60 + 48 * H, false), 30u * 60 + 48 * H);
	EXPECT_EQ(incomeTime(H, H, true), H);
}
