/*
 * ResourceDepotLedgerTest.cpp
 *
 * Solo (goal 24, ISSUES SWG-154 and SWG-150): the Resource Depot keeps resources as "spawn id -> units" lines.
 * Units must never appear or vanish in its bookkeeping: a removal takes at most what a line holds, and putting
 * back units that could not be handed over (a withdrawal that did not fit, a supply sale that could not be paid)
 * leaves the lines and both lifetime totals as they were before the removal.
 */

#include "gtest/gtest.h"

#include "server/zone/objects/structure/depot/ResourceDepotDataComponent.h"

static const uint64 IRON = 1001;
static const uint64 COPPER = 1002;

TEST(ResourceDepotLedgerTest, AddMergesPerSpawnAndCountsIn) {
	ResourceDepotDataComponent depot;

	depot.addUnits(IRON, 500);
	depot.addUnits(COPPER, 200);
	depot.addUnits(IRON, 250);

	EXPECT_EQ(depot.getLineCount(), 2);
	EXPECT_EQ(depot.getUnits(IRON), 750u);
	EXPECT_EQ(depot.getUnits(COPPER), 200u);
	EXPECT_EQ(depot.getTotalUnits(), 950u);
	EXPECT_EQ(depot.getTotalIn(), 950u);
	EXPECT_EQ(depot.getTotalOut(), 0u);
}

TEST(ResourceDepotLedgerTest, AddIgnoresNothing) {
	ResourceDepotDataComponent depot;

	depot.addUnits(0, 500);
	depot.addUnits(IRON, 0);

	EXPECT_TRUE(depot.isEmpty());
	EXPECT_EQ(depot.getTotalIn(), 0u);
}

TEST(ResourceDepotLedgerTest, RemoveTakesAtMostWhatTheLineHolds) {
	ResourceDepotDataComponent depot;
	depot.addUnits(IRON, 300);

	EXPECT_EQ(depot.removeUnits(IRON, 100), 100u);
	EXPECT_EQ(depot.getUnits(IRON), 200u);

	// Asking for more than is there empties the line and reports only what was there.
	EXPECT_EQ(depot.removeUnits(IRON, 5000), 200u);
	EXPECT_TRUE(depot.isEmpty());
	EXPECT_EQ(depot.getTotalOut(), 300u);

	// Nothing left, an unknown spawn, a zero amount: nothing is taken.
	EXPECT_EQ(depot.removeUnits(IRON, 1), 0u);
	EXPECT_EQ(depot.removeUnits(COPPER, 10), 0u);
	EXPECT_EQ(depot.getTotalOut(), 300u);
}

TEST(ResourceDepotLedgerTest, StockAlwaysEqualsInMinusOut) {
	ResourceDepotDataComponent depot;

	depot.addUnits(IRON, 1000);
	depot.addUnits(COPPER, 400);
	depot.removeUnits(IRON, 350);
	depot.removeUnits(COPPER, 999);
	depot.addUnits(COPPER, 25);

	EXPECT_EQ(depot.getTotalUnits(), depot.getTotalIn() - depot.getTotalOut());
	EXPECT_EQ(depot.getTotalUnits(), 675u);
}

// SWG-150: what a failed sale or a withdrawal that did not fit puts back is not new stock.
TEST(ResourceDepotLedgerTest, RestoreUndoesARemoval) {
	ResourceDepotDataComponent depot;
	depot.addUnits(IRON, 1000);
	depot.addUnits(COPPER, 400);

	uint64 taken = depot.removeUnits(IRON, 600);
	depot.restoreUnits(IRON, taken);

	EXPECT_EQ(depot.getUnits(IRON), 1000u);
	EXPECT_EQ(depot.getTotalUnits(), 1400u);
	EXPECT_EQ(depot.getTotalIn(), 1400u);
	EXPECT_EQ(depot.getTotalOut(), 0u);
}

TEST(ResourceDepotLedgerTest, RestoreBringsBackAnEmptiedLine) {
	ResourceDepotDataComponent depot;
	depot.addUnits(IRON, 80);

	uint64 taken = depot.removeUnits(IRON, 80);
	EXPECT_TRUE(depot.isEmpty());

	depot.restoreUnits(IRON, taken);

	EXPECT_EQ(depot.getLineCount(), 1);
	EXPECT_EQ(depot.getUnits(IRON), 80u);
	EXPECT_EQ(depot.getTotalIn(), 80u);
	EXPECT_EQ(depot.getTotalOut(), 0u);
}

TEST(ResourceDepotLedgerTest, PartialRestoreKeepsTheHandedOverPartAsOut) {
	ResourceDepotDataComponent depot;
	depot.addUnits(IRON, 1000);

	// 600 taken, 450 handed over, 150 did not fit and go back.
	uint64 taken = depot.removeUnits(IRON, 600);
	depot.restoreUnits(IRON, taken - 450);

	EXPECT_EQ(depot.getUnits(IRON), 550u);
	EXPECT_EQ(depot.getTotalIn(), 1000u);
	EXPECT_EQ(depot.getTotalOut(), 450u);
	EXPECT_EQ(depot.getTotalUnits(), depot.getTotalIn() - depot.getTotalOut());
}

TEST(ResourceDepotLedgerTest, HarvesterLinksAreKeptOnce) {
	ResourceDepotDataComponent depot;

	depot.addLinkedHarvester(77);
	depot.addLinkedHarvester(77);
	depot.addLinkedHarvester(78);

	EXPECT_EQ(depot.getLinkedHarvesters().size(), 2);
	EXPECT_TRUE(depot.isHarvesterLinked(77));

	depot.removeLinkedHarvester(77);

	EXPECT_FALSE(depot.isHarvesterLinked(77));
	EXPECT_TRUE(depot.isHarvesterLinked(78));
}
