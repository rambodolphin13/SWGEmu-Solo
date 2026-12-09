/*
 * SimulatedMarketLedgerTest.cpp
 *
 * Solo (goal 16): the simulated buyer's saved daily state must come back exactly after a restart, damaged text must
 * be ignored rather than half-applied, and ledger lines must stay valid JSON.
 */

#include "gtest/gtest.h"

#include "server/zone/managers/auction/SimulatedMarketLedger.h"

TEST(SimulatedMarketLedgerTest, DailyStateRoundTrip) {
	SimulatedBuyerDailyState state;
	state.day = 20796;
	state.spent = 1234567;
	state.weaponsArmorSpent = 300000;
	state.componentsSpent = 200000;
	state.consumablesSpent = 100000;
	state.miscSpent = 634567;
	state.reserveSpent = 4000;
	state.accountSpent.put(7, 250000);
	state.accountSpent.put(4294967295ull, 984567);
	state.templatePurchases.put(3123456789ull, 5);

	String text = state.encode();

	SimulatedBuyerDailyState loaded;
	ASSERT_TRUE(loaded.decode(text)) << text.toCharArray();

	EXPECT_EQ(loaded.day, 20796u);
	EXPECT_EQ(loaded.spent, 1234567u);
	EXPECT_EQ(loaded.weaponsArmorSpent, 300000u);
	EXPECT_EQ(loaded.componentsSpent, 200000u);
	EXPECT_EQ(loaded.consumablesSpent, 100000u);
	EXPECT_EQ(loaded.miscSpent, 634567u);
	EXPECT_EQ(loaded.reserveSpent, 4000u);
	ASSERT_EQ(loaded.accountSpent.size(), 2);
	EXPECT_EQ(loaded.accountSpent.get(7ull), 250000u);
	EXPECT_EQ(loaded.accountSpent.get(4294967295ull), 984567u);
	ASSERT_EQ(loaded.templatePurchases.size(), 1);
	EXPECT_EQ(loaded.templatePurchases.get(3123456789ull), 5u);

	EXPECT_EQ(loaded.encode(), text);
}

TEST(SimulatedMarketLedgerTest, EmptyMapsRoundTrip) {
	SimulatedBuyerDailyState state;
	state.day = 1;

	SimulatedBuyerDailyState loaded;
	ASSERT_TRUE(loaded.decode(state.encode()));
	EXPECT_EQ(loaded.day, 1u);
	EXPECT_EQ(loaded.accountSpent.size(), 0);
	EXPECT_EQ(loaded.templatePurchases.size(), 0);
}

TEST(SimulatedMarketLedgerTest, DamagedStateIsIgnored) {
	SimulatedBuyerDailyState state;
	state.day = 99;
	state.spent = 42;

	EXPECT_FALSE(state.decode(""));
	EXPECT_FALSE(state.decode("v2 1 2 3 4 5 6 7 0 0"));
	EXPECT_FALSE(state.decode("v1 1 2 3"));
	EXPECT_FALSE(state.decode("v1 1 2 3 4 5 6 7 1 5"));         // account pair cut short
	EXPECT_FALSE(state.decode("v1 1 2 3 4 5 6 7 0 0 9"));       // trailing number
	EXPECT_FALSE(state.decode("v1 1 2 3 4 5 6 7 0 x"));         // not a number
	EXPECT_FALSE(state.decode("v1 1 2 3 4 5 6 7 99999999999 0")); // absurd count

	// Nothing above may have changed the state.
	EXPECT_EQ(state.day, 99u);
	EXPECT_EQ(state.spent, 42u);
}

TEST(SimulatedMarketLedgerTest, EntryIsOneJsonLine) {
	String line = SimulatedMarketLedger::formatEntry(1765000000, "buyer_purchase", 2500, 0, 281474994758596ull, 12,
		555, 3123456789ull, "A \"quoted\" \\ name\n", "destroyed", 7500);

	EXPECT_STREQ(line.toCharArray(),
		"{\"time\":1765000000,\"flow\":\"buyer_purchase\",\"creditsCreated\":2500,\"creditsDestroyed\":0,"
		"\"character\":281474994758596,\"account\":12,\"object\":555,\"templateCRC\":3123456789,"
		"\"item\":\"A \\\"quoted\\\" \\\\ name\",\"itemFate\":\"destroyed\",\"buyerSpentToday\":7500}");
}
