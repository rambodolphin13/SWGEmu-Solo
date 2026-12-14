#pragma once

#include "server/zone/objects/creature/ai/AiAgent.h"

// Caller holds the pet lock. Calling temporarily copies the owner's
// declaration onto the body. A stored body uses its own template again.
inline void restoreStoredPetFaction(AiAgent* pet) {
	const CreatureTemplate* creature = pet->getCreatureTemplate();
	pet->setFaction(creature != nullptr ? creature->getFaction().hashCode() : 0);
	pet->setPvpStatusBitmask(creature != nullptr ? creature->getPvpBitmask() : 0, false);
}
