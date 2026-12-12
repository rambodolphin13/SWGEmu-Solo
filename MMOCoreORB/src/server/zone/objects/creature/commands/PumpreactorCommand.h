/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef PUMPREACTOR_H_
#define PUMPREACTOR_H_

#include "QueueCommand.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/ship/ShipObject.h"
#include "server/zone/objects/ship/ComponentSlots.h"
#include "server/zone/objects/ship/ReactorPump.h"

class PumpReactorExpiry : public Task {
	ManagedWeakReference<ShipObject*> shipRef;
	uint64 pilotID;

public:
	PumpReactorExpiry(ShipObject* ship, uint64 pilot) : pilotID(pilot) {
		shipRef = ship;
	}

	void run() override {
		ManagedReference<ShipObject*> ship = shipRef.get();
		if (ship == nullptr)
			return;

		Locker locker(ship);
		// A landing can cancel this task as it starts. Never clear a later use.
		if (ship->getPendingTask(ReactorPump::TaskName) != this)
			return;

		ship->removePendingTask(ReactorPump::TaskName);
		ship->updateActualEngineValues();
		auto pilot = ship->getPilot();
		if (pilot != nullptr && pilot->getObjectID() == pilotID)
			pilot->sendSystemMessage("Pump Reactor ended. Normal output restored.");
	}
};

class PumpreactorCommand : public QueueCommand {
public:
	PumpreactorCommand(const String& name, ZoneProcessServer* server) : QueueCommand(name, server) {
	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const override {
		if (!checkStateMask(creature))
			return INVALIDSTATE;
		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		// ObjectController checks the command ability. Its table permits
		// gunners and passengers too, so also check the actual pilot seat.
		if (!creature->isPlayerCreature() || !creature->isPilotingShip())
			return GENERALERROR;

		ManagedReference<ShipObject*> ship = cast<ShipObject*>(creature->getRootParent());
		if (ship == nullptr)
			return GENERALERROR;

		Locker locker(ship, creature);
		auto zone = ship->getZone();
		if (zone == nullptr || !zone->isSpaceZone() || ship->isPobShip() || ship->getPilot() != creature ||
				ship->isHyperspacing() || ship->isShipDocking())
			return GENERALERROR;

		if (!ship->isComponentFunctional(Components::REACTOR) || !ship->isComponentFunctional(Components::ENGINE)) {
			creature->sendSystemMessage("Pump Reactor requires a working reactor and engine.");
			return GENERALERROR;
		}

		if (ship->containsPendingTask(ReactorPump::TaskName) || !creature->checkCooldownRecovery(ReactorPump::TaskName)) {
			creature->sendSystemMessage("Pump Reactor is recharging.");
			return GENERALERROR;
		}

		Reference<Task*> expiry = new PumpReactorExpiry(ship, creature->getObjectID());
		ship->addPendingTask(ReactorPump::TaskName, expiry, ReactorPump::DurationMs);
		creature->updateCooldownTimer(ReactorPump::TaskName, ReactorPump::CooldownMs);
		ship->updateActualEngineValues();
		creature->sendSystemMessage("Pump Reactor active. Reactor and engine output increased.");
		return SUCCESS;
	}
};

#endif //PUMPREACTOR_H_
