/*
 * BankingSuiCallback.h
 *
 * Solo: answers every Banking window (modes in BankingManager.h). The using object is the bank terminal.
 */

#ifndef BANKINGSUICALLBACK_H_
#define BANKINGSUICALLBACK_H_

#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/tangible/banking/BankingManager.h"

class BankingSuiCallback : public SuiCallback {
	int mode;
	String extra;

public:
	BankingSuiCallback(ZoneServer* serv, int mode, const String& extra = "") : SuiCallback(serv), mode(mode), extra(extra) {
	}

	void run(CreatureObject* creature, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
		bool cancelPressed = (eventIndex == 1);

		if (cancelPressed || creature == nullptr)
			return;

		ManagedReference<SceneObject*> terminal = sui->getUsingObject().get();

		if (terminal == nullptr)
			return;

		if (!creature->isInRange(terminal, 16)) {
			creature->sendSystemMessage("You moved too far from the bank terminal.");
			return;
		}

		BankingManager* manager = BankingManager::instance();
		String text = args->size() > 0 ? args->get(0).toString() : "";

		// The creature is already locked (SuiManager::handleSuiEventNotification).

		switch (mode) {
		case BankingManager::SUI_PICK_TIER: {
			if (!sui->isListBox() || text.isEmpty())
				return;

			SuiListBox* list = cast<SuiListBox*>(sui);
			int index = Integer::valueOf(text);

			if (index < 0 || index >= list->getMenuSize())
				return;

			// Rows carry (tier index + 1).
			manager->confirmTier(creature, terminal, (int)list->getMenuObjectID(index) - 1);
			break;
		}

		case BankingManager::SUI_CONFIRM_TIER:
			manager->changeTier(creature, terminal, Integer::valueOf(extra));
			break;

		case BankingManager::SUI_TRANSFER_NAME:
			manager->promptTransferAmount(creature, terminal, text);
			break;

		case BankingManager::SUI_TRANSFER_AMOUNT:
			manager->confirmTransfer(creature, terminal, extra, text);
			break;

		default:
			break;
		}
	}
};

#endif /* BANKINGSUICALLBACK_H_ */
