/*
 * ResourceDepotSuiCallback.h
 *
 * Solo: answers every Resource Depot window (see ResourceDepot.h for the modes).
 */

#ifndef RESOURCEDEPOTSUICALLBACK_H_
#define RESOURCEDEPOTSUICALLBACK_H_

#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/installation/harvester/HarvesterObject.h"
#include "server/zone/objects/structure/depot/ResourceDepot.h"

class ResourceDepotSuiCallback : public SuiCallback {
	int mode;
	bool viewOnly;
	uint64 depotID;
	uint64 spawnID;
	int statIndex;

public:
	ResourceDepotSuiCallback(ZoneServer* serv, int mode, uint64 depotID, bool viewOnly = false, uint64 spawnID = 0, int statIndex = -1)
		: SuiCallback(serv), mode(mode), viewOnly(viewOnly), depotID(depotID), spawnID(spawnID), statIndex(statIndex) {
	}

	void run(CreatureObject* creature, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
		bool cancelPressed = (eventIndex == 1);

		if (cancelPressed || creature == nullptr)
			return;

		ZoneServer* zoneServer = creature->getZoneServer();

		if (zoneServer == nullptr)
			return;

		ManagedReference<SceneObject*> usingObject = sui->getUsingObject().get();

		if (mode == ResourceDepot::SUI_PICK_DEPOT_FOR_HARVESTER) {
			if (!sui->isListBox() || args->size() < 1 || usingObject == nullptr || !usingObject->isInstallationObject())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(args->get(0).toString());

			if (index < 0 || index >= list->getMenuSize())
				return;

			HarvesterObject* harvester = cast<HarvesterObject*>(usingObject.get());

			if (harvester != nullptr)
				ResourceDepot::linkHarvester(creature, harvester, list->getMenuObjectID(index));

			return;
		}

		ManagedReference<SceneObject*> depotObject = zoneServer->getObject(depotID);
		ManagedReference<StructureObject*> depot = depotObject != nullptr && depotObject->isStructureObject() ? cast<StructureObject*>(depotObject.get()) : nullptr;

		if (depot == nullptr || !ResourceDepot::isDepot(depot))
			return;

		if (!ResourceDepot::canUse(creature, depot)) {
			creature->sendSystemMessage("Only the depot's administrators can use it.");
			return;
		}

		switch (mode) {
		case ResourceDepot::SUI_STOCK: {
			// Row 0 (object id 0) opens the stat search; any other row starts a withdrawal.
			if (!sui->isListBox() || args->size() < 1)
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(args->get(0).toString());

			if (index < 0 || index >= list->getMenuSize())
				return;

			uint64 picked = list->getMenuObjectID(index);

			if (picked == 0) {
				ResourceDepot::sendStatPicker(creature, depot, usingObject, viewOnly);
				return;
			}

			if (viewOnly) {
				creature->sendSystemMessage("Withdraw at the depot's terminal. The Depot Link only shows the stock.");
				return;
			}

			ResourceDepot::promptWithdraw(creature, depot, usingObject, picked);
			break;
		}

		case ResourceDepot::SUI_SEARCH_STAT: {
			if (!sui->isListBox() || args->size() < 1)
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(args->get(0).toString());

			if (index < 0 || index >= list->getMenuSize())
				return;

			// Stat rows carry index + 1 (0 would read as "no object").
			ResourceDepot::sendStock(creature, depot, usingObject, viewOnly, (int)list->getMenuObjectID(index) - 1);
			break;
		}

		case ResourceDepot::SUI_PLAN_PICK: {
			// Read only, like the stock: no range check, so the Depot Link can plan too.
			if (!sui->isListBox() || args->size() < 1)
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(args->get(0).toString());

			if (index < 0 || index >= list->getMenuSize())
				return;

			ResourceDepot::promptPlanRuns(creature, depot, usingObject, viewOnly, list->getMenuObjectID(index));
			break;
		}

		case ResourceDepot::SUI_PLAN_RUNS: {
			if (!sui->isInputBox() || args->size() < 1)
				return;

			String text = args->get(0).toString().replaceAll(",", "").trim();
			uint64 runs = 0;

			try {
				runs = UnsignedLong::valueOf(text);
			} catch (...) {
				runs = 0;
			}

			// spawnID carries the schematic's id in this mode.
			ResourceDepot::sendPlan(creature, depot, usingObject, viewOnly, spawnID, runs);
			break;
		}

		case ResourceDepot::SUI_WITHDRAW_AMOUNT: {
			if (!sui->isInputBox() || args->size() < 1)
				return;

			if (!ResourceDepot::inUseRange(creature, usingObject)) {
				creature->sendSystemMessage("You are too far from the depot terminal.");
				return;
			}

			String text = args->get(0).toString().replaceAll(",", "").trim();
			uint64 amount = 0;

			try {
				amount = UnsignedLong::valueOf(text);
			} catch (...) {
				amount = 0;
			}

			if (amount == 0) {
				creature->sendSystemMessage("Enter a number of units.");
				return;
			}

			ResourceDepot::withdraw(creature, depot, spawnID, amount);
			break;
		}

		case ResourceDepot::SUI_DEPOSIT_LIST: {
			if (!sui->isListBox() || args->size() < 1)
				return;

			if (!ResourceDepot::inUseRange(creature, usingObject)) {
				creature->sendSystemMessage("You are too far from the depot terminal.");
				return;
			}

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(args->get(0).toString());

			if (index < 0 || index >= list->getMenuSize())
				return;

			if (ResourceDepot::depositContainer(creature, depot, list->getMenuObjectID(index)))
				ResourceDepot::sendDepositList(creature, depot, usingObject);

			break;
		}

		default:
			break;
		}
	}
};

#endif /* RESOURCEDEPOTSUICALLBACK_H_ */
