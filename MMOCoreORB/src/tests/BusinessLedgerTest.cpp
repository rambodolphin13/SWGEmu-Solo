/*
 * BusinessLedgerTest.cpp
 *
 * Solo (goals 5 and 16, ISSUES SWG-154): the credit bookkeeping of a business (BusinessDataComponent) and the
 * credit text of the bank. Credits must never appear or vanish in the treasury: every change is one of deposit,
 * income, payment received, withdrawal, spending, upkeep or pay-out, a refused move changes nothing, and upkeep the
 * treasury cannot pay becomes debt instead of a negative balance.
 */

#include "gtest/gtest.h"

#include "server/zone/objects/tangible/business/BusinessDataComponent.h"
#include "server/zone/objects/tangible/banking/BankingManager.h"

TEST(BusinessLedgerTest, DepositWithdrawAndSpendAreCounted) {
	BusinessDataComponent biz;

	biz.depositCredits(20000);
	EXPECT_TRUE(biz.withdrawCredits(5000));
	EXPECT_TRUE(biz.spendCredits(3000));

	EXPECT_EQ(biz.getTreasury(), 12000u);
	EXPECT_EQ(biz.getCreditsIn(), 20000u);
	EXPECT_EQ(biz.getCreditsOut(), 5000u);
	EXPECT_EQ(biz.getCreditsSunk(), 3000u);
}

TEST(BusinessLedgerTest, MoreThanTheTreasuryIsRefusedAndChangesNothing) {
	BusinessDataComponent biz;
	biz.depositCredits(1000);

	EXPECT_FALSE(biz.withdrawCredits(1001));
	EXPECT_FALSE(biz.spendCredits(1001));

	EXPECT_EQ(biz.getTreasury(), 1000u);
	EXPECT_EQ(biz.getCreditsOut(), 0u);
	EXPECT_EQ(biz.getCreditsSunk(), 0u);

	EXPECT_TRUE(biz.withdrawCredits(1000));
	EXPECT_EQ(biz.getTreasury(), 0u);
}

TEST(BusinessLedgerTest, UpkeepTheTreasuryCannotPayBecomesDebt) {
	BusinessDataComponent biz;
	biz.depositCredits(700);

	EXPECT_EQ(biz.chargeUpkeep(1000), 700u);

	EXPECT_EQ(biz.getTreasury(), 0u);
	EXPECT_EQ(biz.getUpkeepDebt(), 300u);
	EXPECT_EQ(biz.getCreditsUpkeep(), 700u);

	// With an empty treasury the whole charge is debt.
	EXPECT_EQ(biz.chargeUpkeep(50), 0u);
	EXPECT_EQ(biz.getUpkeepDebt(), 350u);
	EXPECT_EQ(biz.getCreditsUpkeep(), 700u);
}

TEST(BusinessLedgerTest, DebtIsPaidFromNewMoneyAndNeverOverpaid) {
	BusinessDataComponent biz;
	biz.chargeUpkeep(400); // all debt

	EXPECT_EQ(biz.payDebtFrom(150), 150u);
	EXPECT_EQ(biz.getUpkeepDebt(), 250u);

	// 1,000 new credits: only the 250 owed go to the debt.
	EXPECT_EQ(biz.payDebtFrom(1000), 250u);
	EXPECT_EQ(biz.getUpkeepDebt(), 0u);
	EXPECT_EQ(biz.getCreditsUpkeep(), 400u);
	EXPECT_EQ(biz.getTreasury(), 0u);
}

TEST(BusinessLedgerTest, DebtPaidFromTheTreasuryTakesAtMostWhatItHolds) {
	BusinessDataComponent biz;
	biz.chargeUpkeep(900);
	biz.depositCredits(600);

	EXPECT_EQ(biz.payDebtFromTreasury(), 600u);
	EXPECT_EQ(biz.getTreasury(), 0u);
	EXPECT_EQ(biz.getUpkeepDebt(), 300u);

	biz.depositCredits(1000);
	EXPECT_EQ(biz.payDebtFromTreasury(), 300u);
	EXPECT_EQ(biz.getTreasury(), 700u);
	EXPECT_EQ(biz.getUpkeepDebt(), 0u);
	EXPECT_EQ(biz.getCreditsUpkeep(), 900u);
}

TEST(BusinessLedgerTest, IncomeCountsPerDayAndStartsOverOnANewDay) {
	BusinessDataComponent biz;

	biz.addIncome(20000, 1500);
	biz.addIncome(20000, 500);
	EXPECT_EQ(biz.getIncomeToday(20000), 2000u);
	EXPECT_EQ(biz.getIncomeToday(20001), 0u);

	biz.addIncome(20001, 300);
	EXPECT_EQ(biz.getIncomeToday(20001), 300u);
	EXPECT_EQ(biz.getIncomeToday(20000), 0u);

	EXPECT_EQ(biz.getTreasury(), 2300u);
	EXPECT_EQ(biz.getCreditsEarned(), 2300u);
	EXPECT_EQ(biz.getCreditsIn(), 0u); // earned, not deposited
}

TEST(BusinessLedgerTest, PayOutTakesAtMostTheTreasuryAndIsNotAWithdrawal) {
	BusinessDataComponent biz;
	biz.depositCredits(100);

	EXPECT_EQ(biz.payOut(30), 30u);
	EXPECT_EQ(biz.payOut(500), 70u);
	EXPECT_EQ(biz.payOut(10), 0u);

	EXPECT_EQ(biz.getTreasury(), 0u);
	EXPECT_EQ(biz.getCreditsOut(), 0u);
	EXPECT_EQ(biz.getCreditsSunk(), 0u);
}

TEST(BusinessLedgerTest, TheTreasuryIsExactlyTheSumOfItsFlows) {
	BusinessDataComponent biz;
	uint64 received = 0, paidOut = 0, upkeepFromTreasury = 0;

	biz.depositCredits(20000);
	biz.addIncome(20000, 4000);
	biz.receivePayment(2000);
	received += 2000;
	upkeepFromTreasury += biz.chargeUpkeep(1143);
	paidOut += biz.payOut(200); // city tax
	EXPECT_TRUE(biz.withdrawCredits(24000));
	EXPECT_FALSE(biz.spendCredits(5000)); // refused: only 657 left
	upkeepFromTreasury += biz.chargeUpkeep(1143); // 657 paid, 486 debt
	biz.addIncome(20001, 1000);
	upkeepFromTreasury += biz.payDebtFromTreasury();
	paidOut += biz.payOut(9999);

	EXPECT_EQ(biz.getUpkeepDebt(), 0u);
	EXPECT_EQ(biz.getCreditsUpkeep(), upkeepFromTreasury);
	EXPECT_EQ(biz.getTreasury() + biz.getCreditsOut() + biz.getCreditsSunk() + upkeepFromTreasury + paidOut,
			biz.getCreditsIn() + biz.getCreditsEarned() + received);
	EXPECT_EQ(biz.getTreasury(), 0u);
}

TEST(BusinessLedgerTest, ATierUpClearsTierCountersAndKeepsLifetimeTotals) {
	BusinessDataComponent biz;
	biz.found("farm", "Test Farm", 42, 43);
	EXPECT_TRUE(biz.isFounded());
	EXPECT_EQ(biz.getTier(), 1);

	biz.addToCounter("units_produced", 500);
	biz.addToCounter("units_produced", 250);
	biz.addToTierCounterOnly("units_produced", 100);
	biz.addToCounter("nothing", 0);
	EXPECT_TRUE(biz.noteSpawn(7));
	EXPECT_FALSE(biz.noteSpawn(7));

	EXPECT_EQ(biz.getCounter("units_produced"), 850u);
	EXPECT_EQ(biz.getLifetime("units_produced"), 750u);
	EXPECT_EQ(biz.getCounter("nothing"), 0u);

	biz.raiseTier();

	EXPECT_EQ(biz.getTier(), 2);
	EXPECT_EQ(biz.getCounter("units_produced"), 0u);
	EXPECT_EQ(biz.getLifetime("units_produced"), 750u);
	EXPECT_TRUE(biz.noteSpawn(7)); // a new tier counts the spawn again

	for (int i = 0; i < 10; ++i)
		biz.raiseTier();

	EXPECT_EQ(biz.getTier(), (int)BusinessDataComponent::MAXTIER);
}

TEST(BusinessLedgerTest, ABuildAppliesItsLevelOnlyWhenItsTimeIsUp) {
	BusinessDataComponent biz;

	EXPECT_FALSE(biz.advanceBuild(1000)); // nothing building

	biz.startBuild("capacity", 2, 3600);
	EXPECT_TRUE(biz.isBuilding());
	EXPECT_FALSE(biz.advanceBuild(3599));
	EXPECT_EQ(biz.getUpgradeLevel("capacity"), 0);
	EXPECT_EQ(biz.getBuildSecondsLeft(), 1u);

	EXPECT_TRUE(biz.advanceBuild(999999)); // a long stop finishes it once
	EXPECT_EQ(biz.getUpgradeLevel("capacity"), 2);
	EXPECT_FALSE(biz.isBuilding());
	EXPECT_FALSE(biz.advanceBuild(10));

	biz.setUpgradeLevel("capacity", 99);
	EXPECT_EQ(biz.getUpgradeLevel("capacity"), (int)BusinessDataComponent::MAXTIER);
	biz.setUpgradeLevel("capacity", -3);
	EXPECT_EQ(biz.getUpgradeLevel("capacity"), 0);
}

TEST(BankingTextTest, CreditsAreGroupedInThousands) {
	EXPECT_EQ(BankingManager::formatCredits(0), "0");
	EXPECT_EQ(BankingManager::formatCredits(999), "999");
	EXPECT_EQ(BankingManager::formatCredits(1000), "1,000");
	EXPECT_EQ(BankingManager::formatCredits(12345), "12,345");
	EXPECT_EQ(BankingManager::formatCredits(1234567), "1,234,567");
	EXPECT_EQ(BankingManager::formatCredits(-2500), "-2,500");
	EXPECT_EQ(BankingManager::formatCredits(100000000000LL), "100,000,000,000");
}
