/*
 * BusinessSuiCallback.h
 *
 * Solo: answers every business window (modes in BusinessManager.h).
 */

#ifndef BUSINESSSUICALLBACK_H_
#define BUSINESSSUICALLBACK_H_

#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/tangible/business/BusinessManager.h"
#include "server/zone/objects/tangible/business/BusinessDataComponent.h"

class BusinessSuiCallback : public SuiCallback {
	int mode;
	String typeKey;

public:
	BusinessSuiCallback(ZoneServer* serv, int mode, const String& typeKey = "") : SuiCallback(serv), mode(mode), typeKey(typeKey) {
	}

	void run(CreatureObject* creature, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
		bool cancelPressed = (eventIndex == 1);

		if (cancelPressed || creature == nullptr || args->size() < 1)
			return;

		ManagedReference<SceneObject*> usingObject = sui->getUsingObject().get();

		if (usingObject == nullptr)
			return;

		BusinessManager* manager = BusinessManager::instance();
		String text = args->get(0).toString();

		// Founding: the using object is the license.
		if (mode == BusinessManager::SUI_PICK_TYPE || mode == BusinessManager::SUI_NAME) {
			Locker locker(usingObject, creature);

			if (mode == BusinessManager::SUI_PICK_TYPE) {
				if (!sui->isListBox())
					return;

				SuiListBox* list = cast<SuiListBox*>(sui);
				int index = Integer::valueOf(text);

				if (index < 0 || index >= list->getMenuSize())
					return;

				// Rows carry (position in the type list + 1); look the key up again by position.
				String key = manager->getTypeKeyAt((int)list->getMenuObjectID(index) - 1);

				locker.release();
				manager->promptName(creature, usingObject, key);
			} else {
				locker.release();
				manager->foundBusiness(creature, usingObject, typeKey, text);
			}

			return;
		}

		// Everything else: the using object is the Business Terminal.
		Locker locker(usingObject, creature);

		BusinessDataComponent* data = BusinessManager::getBusinessData(usingObject);

		if (data == nullptr)
			return;

		// Same rights as the menu (BusinessManager::handleTerminalMenu): owner-only, view (deposit) or run it.
		bool ownerOnly = mode == BusinessManager::SUI_WITHDRAW || mode == BusinessManager::SUI_RENAME || mode == BusinessManager::SUI_CLOSE ||
			mode == BusinessManager::SUI_PARTNERS || mode == BusinessManager::SUI_ADD_PARTNER;

		if (ownerOnly ? !BusinessManager::isOwner(creature, data) :
				(mode == BusinessManager::SUI_DEPOSIT ? !BusinessManager::canView(creature, data) : !BusinessManager::canManage(creature, data)))
			return;

		bool needsHq = mode != BusinessManager::SUI_CLOSE;

		if (needsHq && !BusinessManager::isInHq(usingObject, data)) {
			creature->sendSystemMessage("Place the Business Terminal inside its HQ building first.");
			return;
		}

		switch (mode) {
		case BusinessManager::SUI_DEPOSIT:
		case BusinessManager::SUI_WITHDRAW: {
			int amount = 0;

			try {
				amount = Integer::valueOf(text.replaceAll(",", "").trim());
			} catch (...) {
				amount = 0;
			}

			if (amount <= 0) {
				creature->sendSystemMessage("Enter a number of credits.");
				return;
			}

			manager->moveCredits(creature, usingObject, mode == BusinessManager::SUI_DEPOSIT, amount);
			break;
		}

		case BusinessManager::SUI_PICK_DEPOT: {
			if (!sui->isListBox())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(text);

			if (index < 0 || index >= list->getMenuSize())
				return;

			manager->linkDepot(creature, usingObject, list->getMenuObjectID(index));
			break;
		}

		case BusinessManager::SUI_UPGRADES: {
			if (!sui->isListBox())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(text);

			if (index < 0 || index >= list->getMenuSize())
				return;

			// Rows carry (position in the track list + 1).
			manager->startUpgrade(creature, usingObject, manager->getUpgradeKeyAt((int)list->getMenuObjectID(index) - 1));
			break;
		}

		case BusinessManager::SUI_PICK_FACTORY: {
			if (!sui->isListBox())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(text);

			if (index < 0 || index >= list->getMenuSize())
				return;

			manager->linkFactory(creature, usingObject, list->getMenuObjectID(index));
			break;
		}

		case BusinessManager::SUI_RENAME:
			manager->rename(creature, usingObject, text);
			break;

		case BusinessManager::SUI_PICK_LINK:
		case BusinessManager::SUI_LINKS:
		case BusinessManager::SUI_STAFF:
		case BusinessManager::SUI_PARTNERS:
		case BusinessManager::SUI_LANDMARKS: {
			if (!sui->isListBox())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(text);

			if (index < 0 || index >= list->getMenuSize())
				return;

			uint64 id = list->getMenuObjectID(index);

			if (mode == BusinessManager::SUI_PICK_LINK)
				manager->linkBusiness(creature, usingObject, id);
			else if (mode == BusinessManager::SUI_LINKS)
				manager->unlinkBusiness(creature, usingObject, id);
			else if (mode == BusinessManager::SUI_STAFF)
				id == 10000 ? manager->dismissStaff(creature, usingObject) : manager->hireStaff(creature, usingObject, (int)id - 1);
			else if (mode == BusinessManager::SUI_PARTNERS)
				id == 1 ? manager->promptAddPartner(creature, usingObject) : manager->removePartner(creature, usingObject, id);
			else
				id == 10000 ? manager->releaseLandmark(creature, usingObject) : manager->buyLandmark(creature, usingObject, (int)id - 1);

			break;
		}

		case BusinessManager::SUI_ADD_PARTNER:
			manager->addPartner(creature, usingObject, text);
			break;

		case BusinessManager::SUI_CLOSE:
			if (text.trim().toUpperCase() != "CLOSE") {
				creature->sendSystemMessage("The business stays open.");
				return;
			}

			manager->closeBusiness(creature, usingObject);
			break;

		default:
			break;
		}
	}
};

#endif /* BUSINESSSUICALLBACK_H_ */
