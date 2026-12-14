// Only the sandbox tester may drive the fixture.
if (verb == "probe" && owner->getFirstName() == "Testcodex") {
	auto device = findCompanion(owner, "Testcodexbrawl");
	if (!device)
		return;
	ManagedReference<TangibleObject*> body = device->getControlledObject();
	auto pet = body->asAiAgent();
	auto character = getCompanionCharacter(device);
	if (!pet || !character)
		return;

	auto galaxy = owner->getZoneServer()->getGalaxyID();
	static std::atomic<uint64> storedItem{0};
	if (rest == "reuse") {
		for (int i = 0; i < 2; ++i) {
			int code = g2Delete(9012345, galaxy, 77777777777200ULL + i, 10 + i);
			owner->sendSystemMessage(String("PROBE reuse ") + String::valueOf(i) + " " + String::valueOf(code));
		}
	} else if (rest == "names") {
		auto pm = owner->getZoneServer()->getPlayerManager();
		if (!pm->existsName("Gtwoqad"))
			owner->sendSystemMessage("PROBE released");
		if (pm->getObjectID("Gtwoqae") == 77777777777100ULL)
			owner->sendSystemMessage("PROBE reused");
		if (g2Delete(9012346, galaxy, 77777777777004ULL, 0) == 1)
			owner->sendSystemMessage("PROBE foreign rejected");
		if (g2Delete(9012345, galaxy, 77777777777101ULL, 0) == 1)
			owner->sendSystemMessage("PROBE failed insert");
	} else if (rest == "deletion") {
		for (int i = 0; i < 5; ++i) {
			int code = g2Delete(9012345, galaxy, 77777777777000ULL + i, i);
			owner->sendSystemMessage(String("PROBE decision ") + String::valueOf(i) + " " + String::valueOf(code));
		}
	} else if (rest == "stuck") {
		Locker pl(pet, owner);
		Locker dl(device);
		auto item = pet->getDefaultWeapon();
		storedItem = item ? item->getObjectID() : 0;
		pet->setFaction(String("imperial").hashCode());
		pet->setPvpStatusBitmask(123, false);
		device->updateStatus(1);
		device->handleObjectMenuSelect(owner, 59);
	} else if (rest == "fixed") {
		{
			Locker pl(pet, owner);
			Locker dl(device);
			auto item = pet->getDefaultWeapon();
			if (item && storedItem && item->getObjectID() == storedItem)
				owner->sendSystemMessage("PROBE slotted item retained");
			if (!device->getStatus() && !pet->getFaction() && pet->getPvpStatusBitmask() != 123)
				owner->sendSystemMessage("PROBE defaults");
		}
		device->callObject(owner);
	} else if (rest == "settle") {
		startTask(owner, device, TASK_HUNT, "", 30);
		failSettlement = true;
		handleCompanionMenu(owner, device, MENU_RECALL);
		{
			Locker lock(character, owner);
			if (getTaskEnd(character) <= now()) {
				failSettlement = false;
				return;
			}
			owner->sendSystemMessage("PROBE pending");
			character->getPlayerObject()->setScreenPlayData(TASK_SCREENPLAY, "task_end", String::valueOf(now() - 1));
			if (!getPlayRefusal(character).isEmpty())
				owner->sendSystemMessage("PROBE blocked");
		}
		showTaskStatus(owner, device);
		failSettlement = false;
		showTaskStatus(owner, device);
		if (!getTaskEnd(character))
			owner->sendSystemMessage("PROBE settled");
	}
	return;
}
