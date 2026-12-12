#pragma once
#include "QueueCommand.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/ship/PilotService.h"

namespace PilotSpecial {
	inline bool execute(Kind kind, CreatureObject* pilot, ShipObject* ship, uint64 id, const String& name) {
		auto fail = [pilot](const String& reason) {
			pilot->sendSystemMessage(reason);
			return false;
		};
		if (kind >= Kind::inspacerepair)
			return offer(pilot, ship, kind, name);

		const char* family = kind <= Kind::eweapons ? "pilotPower" :
			kind == Kind::iffscramble ? PilotEffects::Scramble :
			kind <= Kind::vrepairother ? "pilotRepair" :
			kind <= Kind::jstart3 ? "pilotJumpStart" :
			kind <= Kind::nblast ? "pilotDischarge" :
			kind <= Kind::bstrike3 ? "pilotStrike" : "pilotTrap";
		if (!pilot->checkCooldownRecovery(family))
			return fail("Pilot ability is recharging.");

		int recovery = PilotEffects::Recovery;
		StringBuffer result;
		result << name << " ";
		if (kind <= Kind::eweapons) {
			if (ship->containsPendingTask(PilotEffects::Engines) || ship->containsPendingTask(PilotEffects::Shields) ||
					ship->containsPendingTask(PilotEffects::Weapons))
				return fail("Emergency power already active.");
			bool weapon = false;
			for (int i = Components::WEAPON_START; i < Components::SIZE; ++i)
				weapon |= ship->isComponentInstalled(i) && ship->isComponentFunctional(i);
			if (!ship->isComponentFunctional(Components::REACTOR) ||
					(kind == Kind::ethrust && !ship->isComponentFunctional(Components::ENGINE)) ||
					(kind == Kind::eshields && !ship->isComponentFunctional(Components::SHIELD0)) ||
					(kind == Kind::eweapons && !weapon))
				return fail("Emergency power requires a functioning reactor and receiving system.");
			timed(ship, kind == Kind::ethrust ? PilotEffects::Engines :
						kind == Kind::eshields ? PilotEffects::Shields : PilotEffects::Weapons);
			result << "active for 15 seconds. Other systems running at reduced power.";
		} else if (kind == Kind::iffscramble) {
			timed(ship, PilotEffects::Scramble);
			result << "active for 15 seconds.";
		} else if (kind == Kind::vrepair) {
			if (!redistribute(ship))
				return fail("No component health to redistribute.");
			recovery = 10000;
			result << "redistributed component health.";
		} else if (kind <= Kind::jstart3) {
			ManagedReference<ShipObject*> other = cast<ShipObject*>(pilot->getZoneServer()->getObject(id).get());
			if (!other || other == ship)
				return fail("Select a friendly pilot within 500 m.");
			Locker lock(other, ship);
			if (!friendly(ship, other) || !atControls(other->getPilot(), other))
				return fail("Select a friendly pilot within 500 m.");
			if (kind == Kind::vrepairother) {
				if (!redistribute(other))
					return fail("No component health to redistribute.");
				result << "redistributed component health.";
			} else {
				if (!jumpStart(ship, other, int(kind) - int(Kind::jstart1) + 1))
					return fail("No energy available to transfer.");
				result << "transferred energy.";
			}
			recovery = 10000;
		} else if (ship->isInNoCombatArea()) {
			return fail("Combat is prohibited here.");
		} else if (kind <= Kind::nblast) {
			bool nebula = kind == Kind::nblast;
			if (nebula && !inNebula(ship))
				return fail("Nebula Blast requires a nebula.");
			int hits = pulse(ship, nebula ? 0 : int(kind) - int(Kind::epulse1) + 1, nebula);
			if (hits < 0)
				return fail("Insufficient capacitor energy.");
			if (!hits)
				return fail("No hostile ships within discharge range.");
			result << "ships hit: " << hits;
			recovery = 15000;
		} else {
			int count;
			if (kind <= Kind::bstrike3) {
				ManagedReference<ShipObject*> other = cast<ShipObject*>(pilot->getZoneServer()->getObject(id).get());
				if (!other || !other->isShipAiAgent())
					return fail("Select a hostile NPC ship within 1500 m.");
				Locker lock(other, ship);
				if (!nearby(ship, other, 1500.f) || !other->isAttackableBy(ship) ||
						other->isDisabledInvulnerable() || other->isInNoCombatArea())
					return fail("Select a hostile NPC ship within 1500 m.");
				count = callGroup(ship, other, int(kind) - int(Kind::bstrike1) + 1);
			} else {
				count = callGroup(ship, nullptr, kind == Kind::ptrap1 ? 1 : 2);
			}
			if (!count)
				return fail("No ships available to respond.");
			result << "ships responding: " << count;
		}
		pilot->updateCooldownTimer(family, recovery);
		pilot->sendSystemMessage(result.toString());
		return true;
	}
}

template<PilotSpecial::Kind K>
class PilotSpecialCommand : public QueueCommand {
	String ability;
public:
	PilotSpecialCommand(const String& name, ZoneProcessServer* server)
		: QueueCommand(name, server), ability(name) {}

	int doQueueCommand(CreatureObject* pilot, const uint64& target, const UnicodeString&) const override {
		if (!checkStateMask(pilot))
			return INVALIDSTATE;
		if (!checkInvalidLocomotions(pilot))
			return INVALIDLOCOMOTION;
		if (!pilot->isPlayerCreature() || !pilot->isPilotingShip())
			return GENERALERROR;
		ManagedReference<ShipObject*> ship = cast<ShipObject*>(pilot->getRootParent());
		if (!ship)
			return GENERALERROR;
		Locker lock(ship, pilot);
		if (!PilotSpecial::atControls(pilot, ship))
			return GENERALERROR;
		uint64 id = target && target != pilot->getObjectID() ? target : pilot->getTargetID();
		return PilotSpecial::execute(K, pilot, ship, id, ability) ? SUCCESS : GENERALERROR;
	}
};
