/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef QUESTTASKTIMERMESSAGE_H_
#define QUESTTASKTIMERMESSAGE_H_

#include "ObjectControllerMessage.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"

// Quest journal task timer ("Time Remaining"). Idea from Stardust-3 (AGPL) c5a4214b6, which uses the NGE id 0x444;
// the pre-CU client takes MessageQueueQuestTaskTimerMessage as controller 0x441 with
// std::string questName, u32 taskId, Unicode sourceName, u32 playedTimeTimerEnd. The last field is the END of the
// timer on the client's played-time clock, not a duration: the client counts the playedTime it received at login
// (PlayerObjectImplementation::setOnline sends getTotalPlayedTime()) plus the seconds since.
class QuestTaskTimerMessage : public ObjectControllerMessage {
public:
	QuestTaskTimerMessage(CreatureObject* player, PlayerObject* ghost, const String& questName, int taskId, const String& sourceName, int seconds)
			: ObjectControllerMessage(player->getObjectID(), 0x0B, 0x441) {
		insertAscii(questName.toCharArray());
		insertInt(taskId);
		insertUnicode(UnicodeString(sourceName));
		insertInt(clientPlayedTimeNow(ghost) + seconds);
	}

	static int clientPlayedTimeNow(PlayerObject* ghost) {
		uint64 sessionMs = ghost->getSessionMiliSecs();
		uint64 playedMs = ghost->getPlayedMiliSecs();
		uint64 atLoginMs = playedMs > sessionMs ? playedMs - sessionMs : 0;

		return (int)(atLoginMs / 1000 / 30) + (int)(sessionMs / 1000);
	}
};

#endif /*QUESTTASKTIMERMESSAGE_H_*/
