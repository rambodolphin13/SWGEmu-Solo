// Compile against the server's engine includes and core3client libraries with assertions enabled.
#include "../../../MMOCoreORB/src/server/zone/managers/companion/NamedCompanionParty.h"
#include <cassert>
#include <iostream>

int main() {
	const String legacy = "1 Relief 2 11 First 0 48 1 1 1 1 0 0 22 Second 2 32 0 1 0 1 1 1";
	NamedCompanionParty party;
	assert(party.decode(legacy));
	assert(!party.hasRoleSettings && party.members.size() == 2 && party.encode() == legacy);
	assert(party.members[1].settings.fight == CompanionSettings::PASSIVE);

	party.hasRoleSettings = true;
	auto& first = party.members[0].settings;
	first.role = CompanionSettings::SUPPORT;
	first.priority = CompanionSettings::CONTROL_FIRST;
	first.crowdControl = false;
	first.wounds = true;
	first.buffMask = 63;
	party.members[1].settings.role = CompanionSettings::CONTROL;
	String data;
	assert(party.encodeForSave(data));
	NamedCompanionParty copy;
	assert(copy.decode(data) && copy.hasRoleSettings && copy.encode() == data);
	const auto& restored = copy.members[0].settings;
	assert(restored.role == CompanionSettings::SUPPORT && restored.priority == CompanionSettings::CONTROL_FIRST);
	assert(!restored.crowdControl && !restored.wounds && restored.buffMask == 0);
	assert(copy.members[1].settings.role == CompanionSettings::CONTROL && copy.members[1].settings.crowdControl);

	const String partial = "2 Broken 1 11 First 0 48 1 1 1 1 0 0 ";
	for (const auto* tail : {"", "0 1", "-1 0 1", "6 0 1", "0 4 1", "0 -1 0", "1 1 2", "0 0 0 extra"}) {
		assert(!copy.decode(partial + tail));
		assert(copy.encode() == data);
	}
	std::cout << "Legacy and current party saves passed, invalid saves preserved the previous party" << std::endl;
}
