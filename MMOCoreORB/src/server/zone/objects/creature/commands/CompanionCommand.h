/*
		Solo: /companion opens the companion window (account companions, step 3).

		/companion                     all companions
		/companion <name>              that companion's window
		/companion call <name>         call it
		/companion store [<name>|all]  store one, or every companion that is out
		/companion status              one chat line per companion
		/companion orders              current ground orders and distances
		/companion hold | regroup | focus | retreat | formation wedge|column|off
*/

#ifndef COMPANIONCOMMAND_H_
#define COMPANIONCOMMAND_H_

#include "QueueCommand.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"

class CompanionCommand : public QueueCommand {
public:

	CompanionCommand(const String& name, ZoneProcessServer* server)
		: QueueCommand(name, server) {

	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {

		if (!checkStateMask(creature))
			return INVALIDSTATE;

		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		if (!creature->isPlayerCreature())
			return GENERALERROR;

		server::zone::managers::companion::AccountCompanionManager::instance()->handleCompanionCommand(creature, arguments.toString(), target);

		return SUCCESS;
	}

};

#endif //COMPANIONCOMMAND_H_
