/*
 * PlayerZoneComponent.cpp
 *
 *  Created on: 26/05/2011
 *      Author: victor
 */

#include "PlayerZoneComponent.h"

#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/scene/SceneObject.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/SpaceZone.h"
#include "server/zone/TreeEntry.h"
#include "server/zone/objects/creature/buffs/ConcealBuff.h"
#include "server/zone/objects/intangible/PetControlDevice.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"

void PlayerZoneComponent::notifyInsertToZone(SceneObject* sceneObject, Zone* newZone) const {
	if (sceneObject->isPlayerCreature() && newZone != nullptr) {
		CreatureObject* player = sceneObject->asCreatureObject();

		if (player != nullptr) {
			auto ghost = player->getPlayerObject();

			if (ghost != nullptr) {
				String zoneName = newZone->getZoneName();

				if (!zoneName.isEmpty()) {
					ghost->setSavedTerrainName(zoneName);
				}
			}

			// Remove MaskScent state from concealed players when their buff is for a different zone
			uint32 concealCrc = STRING_HASHCODE("skill_buff_mask_scent");
			Reference<CreatureObject*> playerRef = player;

			if (player->hasBuff(concealCrc)) {
				ConcealBuff* concealBuff = cast<ConcealBuff*>(player->getBuff(concealCrc));

				if (concealBuff != nullptr) {
					Reference<ConcealBuff*> buffRef = concealBuff;
					Reference<Zone*> zoneRef = newZone;

					Core::getTaskManager()->executeTask([buffRef, playerRef, zoneRef] () {
						if (buffRef == nullptr || playerRef == nullptr || zoneRef == nullptr)
							return;

						Locker lock(playerRef);

						if (buffRef->getPlanetName() != zoneRef->getZoneName()) {
							playerRef->clearState(CreatureState::MASKSCENT, true);
						} else {
							playerRef->setState(CreatureState::MASKSCENT, true);
						}
					}, "ClearMaskStateLambda");
				}
			}

			// Ensure no space states are on players in ground zones
			Core::getTaskManager()->executeTask([playerRef] () {
				if (playerRef == nullptr)
					return;

				Locker lock(playerRef);

				playerRef->clearSpaceStates();
			}, "ClearSpaceStatesLambda");
		}
	}

	GroundZoneComponent::notifyInsertToZone(sceneObject, newZone);
}

void PlayerZoneComponent::notifyInsert(SceneObject* sceneObject, TreeEntry* entry) const {
	auto entryObject = static_cast<SceneObject*>(entry);

	if (entryObject == nullptr || entryObject == sceneObject)
		return;

	if (entryObject->isTangibleObject()) {
		auto entryTano = entryObject->asTangibleObject();

		if (entryTano->isInvisible())
			return;
	}

	auto parent = entryObject->getParent().get();

	if (parent != nullptr) {
		return;
	}

	entryObject->sendTo(sceneObject, true, false);
}

void PlayerZoneComponent::notifyDissapear(SceneObject* sceneObject, TreeEntry* entry) const {
	SceneObject* scno = static_cast<SceneObject*>( entry);

	if (scno == sceneObject)
		return;

	scno->sendDestroyTo(sceneObject);
}

void PlayerZoneComponent::switchZone(SceneObject* sceneObject, const String& newTerrainName, float newPostionX, float newPositionZ, float newPositionY, uint64 parentID, bool toggleInvisibility, int playerArrangement) const {
	Vector<uint64> travellingCompanions;

	if (sceneObject->isPlayerCreature()) {
		CreatureObject* player = sceneObject->asCreatureObject();
		PlayerObject* ghost = player->getPlayerObject();

		ManagedReference<SceneObject*> par = sceneObject->getParent().get();

		if (par != nullptr && (par->isVehicleObject() || par->isMount())) {
			player->executeObjectControllerAction(STRING_HASHCODE("dismount"));
		}

		player->clearSpaceStates();

		if (ghost != nullptr) {
			ghost->setSavedParentID(0);

			ghost->setTeleporting(true);
			ghost->setOnLoadScreen(true);
			ghost->updateLastValidatedPosition();
			ghost->setClientLastMovementStamp(0);

			// Solo: account companions that are out travel with you (called again on arrival)
			travellingCompanions = AccountCompanionManager::instance()->getCompanionsOut(player);

			// Landing: the ones aboard your ship come back out too
			Vector<uint64> aboard = AccountCompanionManager::instance()->takeAboard(player->getObjectID());

			for (int i = 0; i < aboard.size(); ++i) {
				if (!travellingCompanions.contains(aboard.get(i)))
					travellingCompanions.add(aboard.get(i));
			}

			// Solo: atmospheric flight seats the pilot in a ship over a ground zone; keep that ship out
			ManagedReference<SceneObject*> newParent = parentID != 0 ? sceneObject->getZoneServer()->getObject(parentID) : nullptr;

			ghost->unloadSpawnedChildren(newParent != nullptr && newParent->isShipObject());
		}

		player->notifyObservers(ObserverEventType::ZONESWITCHED, nullptr, newTerrainName.hashCode());
	}

	GroundZoneComponent::switchZone(sceneObject, newTerrainName, newPostionX, newPositionZ, newPositionY, parentID, toggleInvisibility, playerArrangement);

	if (travellingCompanions.size() > 0)
		AccountCompanionManager::instance()->recallAfterTravel(sceneObject->asCreatureObject(), travellingCompanions);
}

void PlayerZoneComponent::teleport(SceneObject* sceneObject, float newPositionX, float newPositionZ, float newPositionY, uint64 parentID) const {
	CreatureObject* player = nullptr;

	if (sceneObject->isPlayerCreature()) {
		player = sceneObject->asCreatureObject();
	}

	ManagedReference<SceneObject*> par = sceneObject->getParent().get();

	if (player != nullptr && par != nullptr && parentID != 0) {

		if (par->isVehicleObject() || par->isMount()) {
			player->executeObjectControllerAction(STRING_HASHCODE("dismount"));
		}
	}

	GroundZoneComponent::teleport(sceneObject, newPositionX, newPositionZ, newPositionY, parentID);

	// Solo: a pilot seated in a ship over a ground zone (atmospheric flight). The ground teleport sends nothing for a
	// ship parent, so the client has nothing to acknowledge: flagging a teleport here would drop every ship update.
	if (par != nullptr && par->isShipObject() && parentID == par->getObjectID())
		return;

	if (player != nullptr) {
		PlayerObject* ghost = player->getPlayerObject();

		if (ghost != nullptr) {
			ghost->setTeleporting(true);
			ghost->updateLastValidatedPosition();
			ghost->setClientLastMovementStamp(0);
		}
	}
}

/**
 * Updates position of this object to the rest of in range objects
 * @pre { this object is locked}
 * @post { this object is locked, in range objects are updated with the new position }
 * @param lightUpdate if true a standalone message is sent to the in range objects
 */
void PlayerZoneComponent::updateZone(SceneObject* sceneObject, bool lightUpdate, bool sendPackets) const {
	GroundZoneComponent::updateZone(sceneObject, lightUpdate, sendPackets);

	if (sceneObject->isPlayerCreature()) {
		CreatureObject* player = sceneObject->asCreatureObject();
		PlayerObject* ghost = player->getPlayerObject();

		if (ghost != nullptr)
			ghost->setSavedParentID(0);
	}
}

void PlayerZoneComponent::updateZoneWithParent(SceneObject* sceneObject, SceneObject* newParent, bool lightUpdate, bool sendPackets) const {
	GroundZoneComponent::updateZoneWithParent(sceneObject, newParent, lightUpdate, sendPackets);

	if (sceneObject->getParent() != nullptr && sceneObject->isPlayerCreature()) {
		CreatureObject* player = sceneObject->asCreatureObject();
		PlayerObject* ghost = player->getPlayerObject();

		if (ghost != nullptr)
			ghost->setSavedParentID(sceneObject->getParentID());
	}
}
