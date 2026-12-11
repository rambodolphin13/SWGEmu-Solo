/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef QUESTTASKCOUNTERMESSAGE_H_
#define QUESTTASKCOUNTERMESSAGE_H_

#include "ObjectControllerMessage.h"
#include "server/zone/objects/creature/CreatureObject.h"

// Quest journal task counter ("Killed: 3/5"). Idea from Stardust-3 (AGPL) c5a4214b6, which uses the NGE id 0x441;
// the pre-CU client takes MessageQueueQuestTaskCounterMessage as controller 0x440 with
// std::string questName, u32 taskId, Unicode sourceName, u32 counter, u32 counterMax
// (ClientBuild swg-ninja-client ControllerPayloads.h, QuestJournalManager::setCounter).
class QuestTaskCounterMessage : public ObjectControllerMessage {
public:
	QuestTaskCounterMessage(CreatureObject* player, const String& questName, int taskId, const String& sourceName, int counter, int counterMax)
			: ObjectControllerMessage(player->getObjectID(), 0x0B, 0x440) {
		insertAscii(questName.toCharArray());
		insertInt(taskId);
		insertUnicode(UnicodeString(sourceName));
		insertInt(counter);
		insertInt(counterMax);
	}
};

#endif /*QUESTTASKCOUNTERMESSAGE_H_*/
