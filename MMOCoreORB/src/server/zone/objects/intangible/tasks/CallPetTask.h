
#ifndef CALLPETTASK_H_
#define CALLPETTASK_H_

#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/intangible/PetControlDevice.h"

class CallPetTask : public Task {
	ManagedReference<CreatureObject*> player;
	ManagedReference<PetControlDevice*> device;
	Reference<ZoneClientSession*> session;
	Reference<Zone*> origin;
	bool partyCall = false;
	bool ready = false;

public:
	CallPetTask(PetControlDevice* controlDevice, CreatureObject* creo)
		: player(creo), device(controlDevice), session(creo->getClient()), origin(creo->getZone()) {}

	void cancelCompanionTravel() {
		if (device->isAccountCompanion() && player->getPendingTask("call_pet").get() == this)
			device->cancelSpawnObject(player);
	}

	// Bound under the player lock immediately after callObject. A party timer
	// only signals readiness. Its recall must still authorize this exact call.
	bool bindParty(PetControlDevice* expected) {
		if (device != expected || partyCall)
			return false;
		partyCall = true;
		return true;
	}

	bool isReady() const { return ready; }
	bool belongsTo(PetControlDevice* expected) const { return device == expected; }

	void run() override {
		Locker locker(player);

		if (player->getPendingTask("call_pet").get() != this)
			return;

		if (partyCall) {
			ready = true;
			return;
		}

		ManagedReference<TangibleObject*> pet = device->getControlledObject();
		if (pet == nullptr || player->isInCombat()) {
			device->cancelSpawnObject(player);
			return;
		}
		// Lock order shared with PartyRecall and datapad cleanup: owner,
		// pet, device. Locking the pet may temporarily release the owner.
		Locker petLock(pet, player);
		Locker deviceLock(device);
		if (player->getPendingTask("call_pet").get() != this)
			return;
		device->cancelSpawnObject(player);
		if (device->getControlledObject() != pet || !device->isASubChildOf(player) ||
				device->getStatus() == 1 || player->isInCombat() ||
				(device->isAccountCompanion() && (session == nullptr || player->getClient() != session ||
					origin == nullptr || player->getZone() != origin || player->isIncapacitated() || player->isRidingMount())))
			return;
		device->spawnObject(player);
	}
};

#endif /* CALLPETTASK_H_ */
