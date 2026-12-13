#include "gtest/gtest.h"
#include "server/zone/managers/companion/NamedCompanionParty.h"

TEST(NamedCompanionPartyTest, RoundTripAllBehaviorsAndLongIds) {
	NamedCompanionParty p, restored;
	p.name = "Dune_1";
	CompanionSettings s;
	s.fight = CompanionSettings::PASSIVE;
	s.leash = 32;
	s.tank = s.specials = s.heal = s.rest = s.gather = false;
	s.loot = true;
	p.members.push_back({12345678901234567ULL, "First", s});
	p.members.push_back({12, "Second", CompanionSettings()});
	ASSERT_TRUE(restored.decode(p.encode()));
	EXPECT_EQ(p.encode(), restored.encode());
	ASSERT_EQ(2u, restored.members.size());
	const auto& r = restored.members[0];
	EXPECT_EQ(12345678901234567ULL, r.id);
	EXPECT_EQ(String("First"), r.name);
	EXPECT_EQ(CompanionSettings::PASSIVE, r.settings.fight);
	EXPECT_EQ(32, r.settings.leash);
	EXPECT_FALSE(r.settings.tank || r.settings.specials || r.settings.heal || r.settings.rest || r.settings.gather);
	EXPECT_TRUE(r.settings.loot);
}

TEST(NamedCompanionPartyTest, RejectInvalidOrDuplicateMembers) {
	NamedCompanionParty p;
	EXPECT_FALSE(p.decode("1 Team 0"));
	EXPECT_FALSE(p.decode("1 Team 11"));
	EXPECT_FALSE(p.decode("1 Team 1 42 Missing"));
	EXPECT_FALSE(p.decode("1 Team 1 42 Bad 3 64 1 1 1 1 0 1"));
	EXPECT_FALSE(p.decode("1 Team 1 42 Bad 0 65 1 1 1 1 0 1"));
	EXPECT_FALSE(p.decode("1 Team 2 42 One 0 64 1 1 1 1 0 1 42 Two 0 64 1 1 1 1 0 1"));
	EXPECT_FALSE(p.decode("2 Team 1 42 One 0 64 1 1 1 1 0 1"));
}

TEST(NamedCompanionPartyTest, Labels) {
	EXPECT_TRUE(NamedCompanionParty::validName("A-b_2"));
	EXPECT_FALSE(NamedCompanionParty::validName(""));
	EXPECT_FALSE(NamedCompanionParty::validName("two words"));
	EXPECT_FALSE(NamedCompanionParty::validName("1234567890123456789012345"));
}

TEST(NamedCompanionPartyTest, FriendTakesLastSlot) {
	EXPECT_TRUE(NamedCompanionParty::roomForCall(19));
	EXPECT_FALSE(NamedCompanionParty::roomForCall(20));
}
