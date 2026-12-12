/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef REPAIRSHIPCOMPONENTINSLOTCOMMAND_H_
#define REPAIRSHIPCOMPONENTINSLOTCOMMAND_H_

#include "server/zone/objects/ship/ComponentSlots.h"
#include "server/zone/objects/ship/ShipObject.h"
#include "server/zone/objects/ship/ShipDeltaVector.h"
#include "server/zone/objects/ship/ShipSlotRepair.h"
#include "server/zone/objects/transaction/TransactionLog.h"

class RepairShipComponentInSlotCommand : public QueueCommand {
public:

	RepairShipComponentInSlotCommand(const String& name, ZoneProcessServer* server)
		: QueueCommand(name, server) {

	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {

		if (!checkStateMask(creature))
			return INVALIDSTATE;

		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		auto ghost = creature->getPlayerObject().get();

		if (ghost == nullptr || ghost->isTeleporting()) {
			return GENERALERROR;
		}

		StringTokenizer tokenizer(arguments.toString().trim());

		if (!tokenizer.hasMoreTokens())
			return GENERALERROR;

		uint64 shipID = tokenizer.getLongToken();
		int slot = ShipSlotRepair::parseSlot(tokenizer.hasMoreTokens() ? tokenizer.getStringToken().toCharArray() : nullptr, Components::SIZE);

		if (shipID == 0 || slot == ShipSlotRepair::InvalidSlot || tokenizer.hasMoreTokens())
			return GENERALERROR;

		ZoneServer* zoneServer = creature->getZoneServer();

		if (zoneServer == nullptr)
			return GENERALERROR;

		ManagedReference<SceneObject*> shipSceneO = zoneServer->getObject(shipID);

		if (shipSceneO == nullptr || !shipSceneO->isShipObject())
			return GENERALERROR;

		auto ship = shipSceneO->asShipObject();

		if (ship == nullptr)
			return GENERALERROR;

		Locker locker(ship, creature);

		if (ship->getOwner().get() != creature)
			return GENERALERROR;

		int repairCost = 0;
		auto result = ShipSlotRepair::repair(ship, slot, creature->getCashCredits(), ghost->hasGodMode(), DeltaMapCommands::SET, repairCost);
		if (result == ShipSlotRepair::Result::Invalid)
			return GENERALERROR;
		if (result == ShipSlotRepair::Result::InsufficientCash) {
			creature->sendSystemMessage("@error_message:insufficient_funds_cash");
			return GENERALERROR;
		}

		if (repairCost > 0) {
			TransactionLog trx(creature, ship, TrxCode::SHIPPINGSYSTEM, repairCost, true);
			creature->subtractCashCredits(repairCost);

			StringIdChatParameter params("@base_player:prose_pay_success_no_target");
			params.setDI(repairCost);
			creature->sendSystemMessage(params);
		}

		return SUCCESS;
	}

};

#endif //REPAIRSHIPCOMPONENTINSLOTCOMMAND_H_
