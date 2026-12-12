// These tests also run with GoogleTest alone. No zone, database or IDL build needed.
#include "gtest/gtest.h"
#include "server/zone/objects/ship/ShipSlotRepair.h"

namespace {
	using namespace ShipSlotRepair;

	template <class T>
	struct SlotMap {
		T values[112] = {};
		T get(int i) const { return values[i]; }
	};

	// Only the ShipObject operations used by terminal repairs.
	struct TestShip {
		SlotMap<unsigned> crc, flags;
		SlotMap<float> armor, hp, maxArmor, maxHp;
		float hull = 700;
		int sent = 0, restoredCrc = -1;
		bool repairedAll = false;

		TestShip() {
			crc.values[0] = 11;
			crc.values[7] = 22;
			armor.values[0] = hp.values[0] = 50;
			armor.values[7] = 89.25f;
			hp.values[7] = 95.5f;
			maxArmor.values[0] = maxHp.values[0] = 100;
			maxArmor.values[7] = maxHp.values[7] = 100;
		}

		float getTotalShipDamage() const { return 415.25f; }
		void repairShip(float value, bool decay) {
			EXPECT_EQ(1.f, value);
			EXPECT_FALSE(decay);
			repairedAll = true;
		}

		float getChassisMaxHealth() const { return 1000; }
		float getChassisCurrentHealth() const { return hull; }
		void setCurrentChassisHealth(float value, bool, void*, TestShip*) { hull = value; }
		bool isComponentInstalled(int i) const { return crc.get(i) != 0; }
		auto getShipComponentMap() { return &crc; }
		auto getMaxArmorMap() { return &maxArmor; }
		auto getCurrentArmorMap() { return &armor; }
		auto getMaxHitpointsMap() { return &maxHp; }
		auto getCurrentHitpointsMap() { return &hp; }
		bool hasComponentFlag(int i, unsigned f) const { return (flags.get(i) & f) != 0; }
		void removeComponentFlag(int i, unsigned f, bool, TestShip*) { flags.values[i] &= ~f; }
		void setComponentCRC(int i, unsigned value, void*, unsigned char, TestShip*) {
			EXPECT_EQ(crc.get(i), value);
			restoredCrc = i;
		}
		void setComponentArmor(int i, float value, void*, unsigned char, TestShip*) { armor.values[i] = value; }
		void setComponentHitpoints(int i, float value, void*, unsigned char, TestShip*) { hp.values[i] = value; }
		TestShip* getDeltaVector() { return this; }
		void sendMessages(TestShip* ship) { EXPECT_EQ(this, ship); ++sent; }
	};

	TEST(ShipSlotRepairTest, ClientSlotAndMissingArgumentAreDistinct) {
		EXPECT_EQ(WholeShip, parseSlot(nullptr, 112));
		EXPECT_EQ(Chassis, parseSlot("112", 112));
		EXPECT_EQ(Chassis, parseSlot("-1", 112));
		EXPECT_EQ(0, parseSlot("0", 112));
		EXPECT_EQ(111, parseSlot("111", 112));
		for (auto token : {"", "113", "-2", "7x", "reactor", "9999999999999999"})
			EXPECT_EQ(InvalidSlot, parseSlot(token, 112));
	}

	TEST(ShipSlotRepairTest, ComponentOnlyAndRepeatIsFree) {
		TestShip ship;
		int cost = 0;
		ship.flags.values[0] = ShipComponentFlag::DISABLED;
		ship.flags.values[7] = ShipComponentFlag::DEMOLISHED | ShipComponentFlag::DISABLED;
		ASSERT_EQ(Result::Repaired, repair(&ship, 7, 15, false, 2, cost));
		EXPECT_EQ(15, cost); // 10.75 + 4.5, truncated once
		EXPECT_EQ(100, ship.armor.get(7));
		EXPECT_EQ(100, ship.hp.get(7));
		EXPECT_EQ(7, ship.restoredCrc);
		EXPECT_EQ(0u, ship.flags.get(7));
		EXPECT_EQ(ShipComponentFlag::DISABLED, ship.flags.get(0));
		EXPECT_EQ(50, ship.armor.get(0));
		EXPECT_EQ(50, ship.hp.get(0));
		EXPECT_EQ(700, ship.hull);
		EXPECT_FALSE(ship.repairedAll);
		EXPECT_EQ(Result::NoDamage, repair(&ship, 7, 0, false, 2, cost));
		EXPECT_EQ(0, cost);
		EXPECT_EQ(1, ship.sent);
	}

	TEST(ShipSlotRepairTest, RepairChassisLeavesBothComponentsAlone) {
		TestShip ship;
		int cost = 0;
		ASSERT_EQ(Result::Repaired, repair(&ship, parseSlot("112", 112), 300, false, 2, cost));
		EXPECT_EQ(300, cost);
		EXPECT_EQ(1000, ship.hull);
		EXPECT_EQ(50, ship.hp.get(0));
		EXPECT_EQ(89.25f, ship.armor.get(7));
		EXPECT_FALSE(ship.repairedAll);
		EXPECT_EQ(1, ship.sent);
	}

	TEST(ShipSlotRepairTest, EmptySlotAndShortFundsCannotChangeTheShip) {
		TestShip ship;
		int cost = 0;
		EXPECT_EQ(Result::Invalid, repair(&ship, 3, 500, false, 2, cost));
		EXPECT_EQ(Result::InsufficientCash, repair(&ship, 7, 14, false, 2, cost));
		EXPECT_EQ(Result::InsufficientCash, repair(&ship, Chassis, 299, false, 2, cost));
		EXPECT_EQ(700, ship.hull);
		EXPECT_EQ(89.25f, ship.armor.get(7));
		EXPECT_EQ(95.5f, ship.hp.get(7));
		EXPECT_EQ(0, ship.sent);
		EXPECT_FALSE(ship.repairedAll);
	}

	TEST(ShipSlotRepairTest, GodModeWaivesPriceButKeepsSlotScope) {
		TestShip ship;
		int cost = 0;
		ASSERT_EQ(Result::Repaired, repair(&ship, 0, 0, true, 2, cost));
		EXPECT_EQ(0, cost);
		EXPECT_EQ(100, ship.hp.get(0));
		EXPECT_EQ(95.5f, ship.hp.get(7));
		EXPECT_EQ(700, ship.hull);
	}

	TEST(ShipSlotRepairTest, DamageRepairPreservesPowerState) {
		TestShip ship;
		int cost = 0;
		unsigned power = ShipComponentFlag::DISABLED_NEEDS_POWER | ShipComponentFlag::DISABLED;
		ship.flags.values[7] = power | ShipComponentFlag::DEMOLISHED;
		ASSERT_EQ(Result::Repaired, repair(&ship, 7, 15, false, 2, cost));
		EXPECT_EQ(power, ship.flags.get(7));
		EXPECT_EQ(7, ship.restoredCrc);
	}

	TEST(ShipSlotRepairTest, NoSlotKeepsWholeShipPath) {
		TestShip ship;
		int cost = 0;
		EXPECT_EQ(Result::InsufficientCash, repair(&ship, WholeShip, 414, false, 2, cost));
		EXPECT_FALSE(ship.repairedAll);
		EXPECT_EQ(Result::Repaired, repair(&ship, WholeShip, 415, false, 2, cost));
		EXPECT_TRUE(ship.repairedAll);
		EXPECT_EQ(415, cost);
	}
}
