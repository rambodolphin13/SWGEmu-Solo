/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef STATCOMMAND_H_
#define STATCOMMAND_H_

#include "server/zone/managers/skill/StatBreakdown.h"

// Solo: "/stat [word]" opens the stat breakdown window (StatBreakdown.h): every stat and where each part comes
// from. A word narrows the list (e.g. "/stat rifle", "/stat medical", "/stat armour").
class StatCommand : public QueueCommand {
public:

	StatCommand(const String& name, ZoneProcessServer* server)
		: QueueCommand(name, server) {

	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {

		if (!checkStateMask(creature))
			return INVALIDSTATE;

		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		if (!creature->isPlayerCreature())
			return GENERALERROR;

		String filter = arguments.toString().trim();

		StatBreakdown::sendMainWindow(creature, filter);

		return SUCCESS;
	}

};

#endif //STATCOMMAND_H_
