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

#include "server/zone/managers/companion/CompanionSummon.h"
#include <atomic>
#include <thread>

TEST(NamedCompanionPartyTest, ConcurrentCallersAndFailureCleanup) {
	std::atomic<int> ready{0}, checked{0}, winners{0};
	auto offline = [](uint64) { return false; };
	auto call = [&]() {
		CompanionSummon claim;
		++ready;
		while (ready < 2)
			std::this_thread::yield();
		if (claim.reserve(42, offline))
			++winners;
		++checked;
		while (checked < 2) // neither call has published or returned yet
			std::this_thread::yield();
	};
	std::thread first(call), second(call);
	first.join();
	second.join();
	EXPECT_EQ(1, winners.load());

	{
		CompanionSummon alreadyOut;
		EXPECT_FALSE(alreadyOut.reserve(42, [](uint64) { return true; }));
	}
	CompanionSummon afterFailure, other;
	EXPECT_FALSE(CompanionSummon::inProgress(42));
	EXPECT_TRUE(afterFailure.reserve(42, offline));
	EXPECT_TRUE(CompanionSummon::inProgress(42));
	EXPECT_TRUE(other.reserve(43, offline));
}

TEST(NamedCompanionPartyTest, SharedClaimExcludesTaskAndDeletionUntilUnwind) {
	const uint64 id = 281474976710699ULL;
	try {
		CompanionSummon spawn;
		ASSERT_TRUE(spawn.reserve(id));
		CompanionSummon task, deletion;
		EXPECT_FALSE(task.reserve(id));
		EXPECT_FALSE(deletion.reserve(id));
		throw 1; // interrupted between acquisition and publication
	} catch (int) {
	}
	EXPECT_FALSE(CompanionSummon::inProgress(id));
	CompanionSummon retry;
	EXPECT_TRUE(retry.reserve(id));
}

TEST(NamedCompanionPartyTest, StaleRoleTargetAfterCrossLock) {
	EXPECT_TRUE(NamedCompanionParty::canRestore(true, true, false, false, true));
	EXPECT_FALSE(NamedCompanionParty::canRestore(false, true, false, false, true));
	EXPECT_FALSE(NamedCompanionParty::canRestore(true, false, false, false, true));
	EXPECT_FALSE(NamedCompanionParty::canRestore(true, true, false, true, true));
	EXPECT_FALSE(NamedCompanionParty::canRestore(true, true, true, false, true));
	EXPECT_FALSE(NamedCompanionParty::canRestore(true, true, false, false, false));
}

TEST(NamedCompanionPartyTest, DuplicateOrMalformedSavePreservesPreset) {
	NamedCompanionParty p;
	p.name = "Dunes";
	p.members.push_back({42, "First", CompanionSettings()});
	String saved;
	ASSERT_TRUE(p.encodeForSave(saved));
	const String original = saved;
	p.members.push_back({42, "Second", CompanionSettings()});
	EXPECT_FALSE(p.encodeForSave(saved));
	EXPECT_EQ(original, saved);
	p.members.back().id = 43;
	p.members.back().settings.leash = 999;
	EXPECT_FALSE(p.encodeForSave(saved));
	EXPECT_EQ(original, saved);
}

TEST(NamedCompanionPartyTest, LostGroupSlotReportsOnlyCurrentStandIn) {
	EXPECT_TRUE(NamedCompanionParty::missedGroup(true, true, false));
	EXPECT_FALSE(NamedCompanionParty::missedGroup(true, true, true));
	EXPECT_FALSE(NamedCompanionParty::missedGroup(false, true, false));
	EXPECT_FALSE(NamedCompanionParty::missedGroup(true, false, false));
}

TEST(NamedCompanionPartyTest, SameZoneMoveAndFactionChange) {
	EXPECT_TRUE(PetCallRules::allowed(false, true));
	EXPECT_FALSE(PetCallRules::allowed(true, true));
	EXPECT_FALSE(PetCallRules::allowed(false, false));
}

TEST(NamedCompanionPartyTest, DirtyPromotionRequiresLiveRow) {
	String condition = CompanionRoster::liveRow("d");
	EXPECT_NE(-1, condition.indexOf("NOT EXISTS"));
	EXPECT_NE(-1, condition.indexOf("deleted_characters"));
	EXPECT_NE(-1, condition.indexOf("d.character_oid"));
	EXPECT_NE(-1, condition.indexOf("d.galaxy_id"));
}

TEST(NamedCompanionPartyTest, StoreOnlyRepairsAnOrphan) {
	EXPECT_TRUE(PetCallRules::repair(true, false, false, false));
	EXPECT_FALSE(PetCallRules::repair(false, false, false, false));
	EXPECT_FALSE(PetCallRules::repair(true, true, false, false));
	EXPECT_FALSE(PetCallRules::repair(true, false, true, false));
	EXPECT_FALSE(PetCallRules::repair(true, false, false, true));
}

TEST(NamedCompanionPartyTest, PublicationIsAnIdAndOldStoreCannotEraseReplacement) {
	CompanionPublications out;
	out.publish(42, 111, 222);
	EXPECT_TRUE(out.contains(42));
	out.publish(42, 112, 223);
	out.remove(42, 111, 222);
	EXPECT_TRUE(out.contains(42));
	out.remove(42, 112, 223);
	EXPECT_FALSE(out.contains(42));
}
