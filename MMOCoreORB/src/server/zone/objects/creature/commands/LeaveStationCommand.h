/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef LEAVESTATION_H_
#define LEAVESTATION_H_

#include "QueueCommand.h"
#include "server/zone/objects/cell/CellObject.h"

class LeaveStationCommand : public QueueCommand {
public:

	LeaveStationCommand(const String& name, ZoneProcessServer* server) : QueueCommand(name, server) {
	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {
		if (!creature->isInShipStation()) {
			return GENERALERROR;
		}

		SceneObject* parent = creature->getParent().get();

		if (parent == nullptr) {
			return GENERALERROR;
		}

		ManagedReference<SceneObject*> cellParent = parent->getParent().get();

		if (cellParent == nullptr || !cellParent->isCellObject()) {
			return GENERALERROR;
		}

		CellObject* cell = cast<CellObject*>(cellParent.get());

		if (cell == nullptr) {
			return GENERALERROR;
		}

		// Seated coordinates are local to the station. Returning them as cell
		// coordinates puts the gunner at the room origin, away from the ladder.
		const auto seatedPosition = creature->getPosition();
		const auto movementCounter = creature->getMovementCounter();
		if (parent->isPilotChair() || parent->isOperationsChair() || parent->isShipTurret()) {
			creature->setPosition(parent->getPositionX(), parent->getPositionZ(), parent->getPositionY());
		}

		// Reset player movement counter
		creature->setMovementCounter(0);

		if (!cell->transferObject(creature, -1, true)) {
			creature->setPosition(seatedPosition.getX(), seatedPosition.getZ(), seatedPosition.getY());
			creature->setMovementCounter(movementCounter);
			return GENERALERROR;
		}

		creature->clearSpaceStates();
		creature->setState(CreatureState::SHIPINTERIOR);
		return SUCCESS;
	}
};

#endif //LEAVESTATION_H_
