/*
		Solo: account companions. One step of the "send on a task" windows.
*/

#ifndef ACCOUNTCOMPANIONSUICALLBACK_H_
#define ACCOUNTCOMPANIONSUICALLBACK_H_

#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"

class AccountCompanionSuiCallback : public SuiCallback {
	uint64 deviceID;
	int stage;
	String kind;
	String spawnName;

public:
	AccountCompanionSuiCallback(ZoneServer* server, uint64 deviceID, int stage, const String& kind = "", const String& spawnName = "")
		: SuiCallback(server), deviceID(deviceID), stage(stage), kind(kind), spawnName(spawnName) {
	}

	void run(CreatureObject* creature, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
		bool cancelPressed = (eventIndex == 1);

		if (creature == nullptr || sui == nullptr)
			return;

		// Closed, or OK on an information window (Abilities): back to the companion window it came from, if any
		if (cancelPressed || stage == AccountCompanionManager::STAGE_INFO) {
			AccountCompanionManager::instance()->handleSuiClosed(creature, deviceID, stage);
			return;
		}

		if (!sui->isListBox() || args == nullptr || args->size() < 1)
			return;

		SuiListBox* listBox = cast<SuiListBox*>(sui);

		int index = Integer::valueOf(args->get(0).toString());

		if (index < 0 || index >= listBox->getMenuSize())
			return;

		AccountCompanionManager::instance()->handleTaskSui(creature, deviceID, stage, listBox->getMenuObjectID(index), kind, spawnName);
	}
};

#endif /* ACCOUNTCOMPANIONSUICALLBACK_H_ */
