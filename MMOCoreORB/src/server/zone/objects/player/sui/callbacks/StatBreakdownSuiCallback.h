/*
 * StatBreakdownSuiCallback.h
 *
 * Solo: answers the "/stat" windows (StatBreakdown.h). The list's "Details" opens one stat; the detail's "Back"
 * opens the list again with the same search.
 */

#ifndef STATBREAKDOWNSUICALLBACK_H_
#define STATBREAKDOWNSUICALLBACK_H_

#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/managers/skill/StatBreakdown.h"

class StatBreakdownSuiCallback : public SuiCallback {
public:
	static const int MAIN = 0;
	static const int DETAIL = 1;

private:
	int mode;
	Vector<String> keys; // MAIN: row object id n (from 1) -> keys[n - 1]; headers have id 0
	String filter;

public:
	StatBreakdownSuiCallback(ZoneServer* serv, int mode, const Vector<String>& keys, const String& filter)
		: SuiCallback(serv), mode(mode), keys(keys), filter(filter) {
	}

	void run(CreatureObject* creature, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
		bool cancelPressed = (eventIndex == 1);

		if (cancelPressed || creature == nullptr || !creature->isPlayerCreature())
			return;

		if (mode == DETAIL) {
			StatBreakdown::sendMainWindow(creature, filter);
			return;
		}

		if (!sui->isListBox() || args->size() < 1)
			return;

		SuiListBox* list = cast<SuiListBox*>(sui);
		int index = Integer::valueOf(args->get(0).toString());

		if (index < 0 || index >= list->getMenuSize()) {
			StatBreakdown::sendMainWindow(creature, filter);
			return;
		}

		uint64 row = list->getMenuObjectID(index);

		if (row < 1 || row > (uint64)keys.size()) {
			// A section header: show the list again.
			StatBreakdown::sendMainWindow(creature, filter);
			return;
		}

		StatBreakdown::sendDetailWindow(creature, keys.get((int)row - 1), filter);
	}
};

#endif /* STATBREAKDOWNSUICALLBACK_H_ */
