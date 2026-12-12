#ifndef SHIPSLOTREPAIR_H_
#define SHIPSLOTREPAIR_H_

#include "ShipComponentFlag.h"
#include <cmath>
#include <limits>

namespace ShipSlotRepair {
	// The client uses SCST_num_types for the chassis. Only a missing argument
	// requests a full repair (used by the DevKit launch scenarios).
	constexpr int Chassis = -1;
	constexpr int WholeShip = -2;
	constexpr int InvalidSlot = -3;

	inline int parseSlot(const char* token, int componentCount) {
		if (token == nullptr)
			return WholeShip;

		if (*token == '\0')
			return InvalidSlot;

		if (token[0] == '-' && token[1] == '1' && token[2] == '\0')
			return Chassis;

		// StringTokenizer::getIntToken uses atoi, so a typo could select reactor 0.
		int slot = 0;
		for (; *token; ++token) {
			if (*token < '0' || *token > '9')
				return InvalidSlot;

			slot = slot * 10 + (*token - '0');
			if (slot > componentCount)
				return InvalidSlot;
		}

		return slot == componentCount ? Chassis : slot;
	}

	enum class Result { Invalid, NoDamage, InsufficientCash, Repaired };

	// Caller holds the ship lock throughout this operation and the cash transfer.
	// A terminal repair restores health without decay or a recharge of other systems.
	template <typename Ship>
	Result repair(Ship* ship, int slot, int cash, bool godMode, unsigned char setCommand, int& cost) {
		cost = 0;
		float damage;
		if (slot == WholeShip) {
			damage = ship->getTotalShipDamage();
		} else if (slot == Chassis) {
			damage = ship->getChassisMaxHealth() - ship->getChassisCurrentHealth();
		} else {
			if (slot < 0 || !ship->isComponentInstalled(slot))
				return Result::Invalid;

			float armor = ship->getMaxArmorMap()->get(slot) - ship->getCurrentArmorMap()->get(slot);
			float hp = ship->getMaxHitpointsMap()->get(slot) - ship->getCurrentHitpointsMap()->get(slot);
			damage = (armor < 0 ? 0.f : armor) + (hp < 0 ? 0.f : hp);
		}

		if (!std::isfinite(damage) || static_cast<double>(damage) > std::numeric_limits<int>::max())
			return Result::Invalid;

		if (damage <= 0.f)
			return Result::NoDamage;

		// Keep the existing one credit per whole point, rounded down after summing.
		cost = godMode ? 0 : static_cast<int>(damage);
		if (cost > 0 && cost > cash)
			return Result::InsufficientCash;

		if (slot == WholeShip) {
			ship->repairShip(1.f, false);
			return Result::Repaired;
		}

		auto delta = ship->getDeltaVector();
		if (slot == Chassis) {
			ship->setCurrentChassisHealth(ship->getChassisMaxHealth(), false, nullptr, delta);
		} else {
			// Clear damage flags in one packed-map update. A repair does not
			// toggle active equipment or restore power to an unpowered part.
			bool demolished = ship->hasComponentFlag(slot, ShipComponentFlag::DEMOLISHED);
			unsigned flags = ShipComponentFlag::DEMOLISHED;
			if (!ship->hasComponentFlag(slot, ShipComponentFlag::DISABLED_NEEDS_POWER))
				flags |= ShipComponentFlag::DISABLED;
			ship->removeComponentFlag(slot, flags, false, delta);
			if (demolished)
				ship->setComponentCRC(slot, ship->getShipComponentMap()->get(slot), nullptr, setCommand, delta);

			ship->setComponentArmor(slot, ship->getMaxArmorMap()->get(slot), nullptr, setCommand, delta);
			ship->setComponentHitpoints(slot, ship->getMaxHitpointsMap()->get(slot), nullptr, setCommand, delta);
		}

		if (delta != nullptr)
			delta->sendMessages(ship);

		return Result::Repaired;
	}
}

#endif
