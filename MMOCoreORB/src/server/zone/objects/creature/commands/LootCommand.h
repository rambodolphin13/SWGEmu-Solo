/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef LOOTCOMMAND_H_
#define LOOTCOMMAND_H_

#include "server/zone/objects/scene/SceneObject.h"
#include "server/zone/managers/player/PlayerManager.h"
#include "server/zone/managers/group/GroupLootTask.h"
#include "server/zone/objects/transaction/TransactionLog.h"

class LootCommand : public QueueCommand {

public:
	enum {
		NOPICKUPITEMS = 0,
		ITEMFOROTHER = 1,
		PICKEDANDREMAINING = 2,
		PICKEDANDEMPTY = 3
	};

	static constexpr float AREA_LOOT_RANGE = 32.f;

	LootCommand(const String& name, ZoneProcessServer* server)
		: QueueCommand(name, server) {

	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {
		if (!checkStateMask(creature))
			return INVALIDSTATE;

		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		ZoneServer* zoneServer = server->getZoneServer();

		if (zoneServer == nullptr)
			return GENERALERROR;

		String lootArgs = arguments.toString();
		lootArgs.toLowerCase();

		// Solo/QOL area loot. Use /loot all or /loot area to loot all owned AI corpses nearby.
		if (lootArgs.beginsWith("all") || lootArgs.beginsWith("area")) {
			int lootedCorpses = areaLoot(creature, zoneServer, AREA_LOOT_RANGE);

			if (lootedCorpses > 0) {
				StringBuffer msg;
				msg << "Area looted " << lootedCorpses << " corpse" << (lootedCorpses == 1 ? "." : "s.");
				creature->sendSystemMessage(msg.toString());
			} else {
				creature->sendSystemMessage("No lootable corpses found nearby.");
			}

			return SUCCESS;
		}

		ManagedReference<SceneObject*> targetObject = zoneServer->getObject(target);

		if (targetObject == nullptr || !targetObject->isAiAgent())
			return INVALIDTARGET;

		AiAgent* agent = targetObject.castTo<AiAgent*>();

		if (agent == nullptr)
			return INVALIDTARGET;

		Locker locker(agent, creature);

		if (!agent->isDead() || creature->isDead())
			return GENERALERROR;

		if (!checkDistance(agent, creature, 16)) {
			creature->sendSystemMessage("@error_message:target_out_of_range"); //"Your target is out of range for this action."
			return GENERALERROR;
		}

		bool lootAll = false;

		// Get the corpse's inventory.
		SceneObject* lootContainer = agent->getSlottedObject("inventory");

		if (lootContainer == nullptr) {
			return GENERALERROR;
		}

		PlayerManager* playerManager = zoneServer->getPlayerManager();

		if (playerManager == nullptr)
			return GENERALERROR;

		const ContainerPermissions* permissions = lootContainer->getContainerPermissions();

		if (permissions == nullptr)
			return GENERALERROR;

		// Determine the loot rights.
		uint64 ownerID = permissions->getOwnerID();

		bool looterIsOwner = (ownerID == creature->getObjectID());
		bool groupIsOwner = (ownerID == creature->getGroupID());

		// Allow player to loot the corpse if they own it.
		if (looterIsOwner) {
			if (lootAll) {
				playerManager->lootAll(creature, agent);
			} else {
				//Check if the corpse's inventory contains any items.
				if (lootContainer->getContainerObjectsSize() < 1) {
  					creature->sendSystemMessage("@error_message:corpse_empty"); //"You find nothing else of value on the selected corpse."
  					playerManager->rescheduleCorpseDestruction(creature, agent);
  				} else {
					agent->notifyObservers(ObserverEventType::LOOTCREATURE, creature, 0);
					lootContainer->openContainerTo(creature);
				}
			}

			return SUCCESS;
		}

		// If player and their group don't own the corpse, pick up any owned items left on corpse due to full inventory, then fail.
		if (!groupIsOwner) {
			int pickupResult = pickupOwnedItems(agent, creature, lootContainer);
			if (pickupResult < 2) { //Player didn't pickup an item nor is one available for them.
				StringIdChatParameter noPermission("error_message","no_corpse_permission"); //"You do not have permission to access this corpse."
				creature->sendSystemMessage(noPermission);
				return GENERALERROR;
			} else if (pickupResult == PICKEDANDEMPTY) {
				playerManager->rescheduleCorpseDestruction(creature, agent);
				return SUCCESS;
			}

			return SUCCESS;
		}

		// If looter's group is the owner, attempt to pick up any owned items, then process group loot rule.
		int pickupResult = pickupOwnedItems(agent, creature, lootContainer);

		switch (pickupResult) {
		case NOPICKUPITEMS: //No items available for anyone to pickup.
			break;
		case ITEMFOROTHER: //No items available for looter to pickup, but one is available for someone else.
			agent->notifyObservers(ObserverEventType::LOOTCREATURE, creature, 0);
			lootContainer->openContainerTo(creature);
			return SUCCESS;
		case PICKEDANDREMAINING: //An item was available for the looter, there are items remaining.
			return SUCCESS;
		case PICKEDANDEMPTY: //An item was available for the looter, there are NO items remaining.
			playerManager->rescheduleCorpseDestruction(creature, agent);
			return SUCCESS;
		default:
			break;
		}

		ManagedReference<GroupObject*> group = creature->getGroup();

		if (group == nullptr)
			return GENERALERROR;

		GroupLootTask* task = new GroupLootTask(group, creature, agent, lootAll);

		if (task != nullptr)
			task->execute();

		return SUCCESS;
	}

	int areaLoot(CreatureObject* creature, ZoneServer* zoneServer, float range) const {
		Zone* zone = creature->getZone();

		if (zone == nullptr)
			return 0;

		PlayerManager* playerManager = zoneServer->getPlayerManager();

		if (playerManager == nullptr)
			return 0;

		auto inRange = SortedVector<ManagedReference<TreeEntry*> >();
		inRange.setAllowDuplicateInsertPlan();

		zone->getInRangeObjects(creature->getWorldPositionX(), creature->getWorldPositionZ(), creature->getWorldPositionY(), range, &inRange, true);

		int lootedCorpses = 0;

		// Group id whose corpses count as the player's own: set only when no other player is in the group
		// (the other members are the player's companions), so real group loot rules are never bypassed.
		uint64 soloGroupID = 0;
		ManagedReference<GroupObject*> group = creature->getGroup();

		if (group != nullptr && group->getNumberOfPlayerMembers() <= 1)
			soloGroupID = group->getObjectID();

		for (int i = 0; i < inRange.size(); ++i) {
			SceneObject* sceneObject = static_cast<SceneObject*>(inRange.get(i).get());

			if (sceneObject == nullptr || !sceneObject->isAiAgent())
				continue;

			AiAgent* agent = sceneObject->asAiAgent();

			if (agent == nullptr || !agent->isDead() || creature->isDead())
				continue;

			if (!checkDistance(agent, creature, range))
				continue;

			SceneObject* lootContainer = agent->getSlottedObject("inventory");

			if (lootContainer == nullptr)
				continue;

			const ContainerPermissions* permissions = lootContainer->getContainerPermissions();

			if (permissions == nullptr)
				continue;

			// Only area-loot corpses owned by this player. This avoids bypassing group loot rules.
			// Solo: a called companion puts the player in a group, so kills belong to the group.
			// Accept those too when the player is the group's only real player.
			uint64 ownerID = permissions->getOwnerID();

			if (ownerID != creature->getObjectID() && !(soloGroupID != 0 && ownerID == soloGroupID))
				continue;

			playerManager->lootAll(creature, agent);
			++lootedCorpses;
		}

		return lootedCorpses;
	}

	int pickupOwnedItems(AiAgent* ai, CreatureObject* creature, SceneObject* lootContainer) const {
		/* Return codes:
		 * NOPICKUPITEMS: No items available for anyone to pickup.
		 * ITEMFOROTHER: No items available for looter to pickup, but one is available for someone else.
		 * PICKEDANDREMAINING: An item was available for the looter, there are items remaining.
		 * PICKEDANDEMPTY: An item was available for the looter, there are NO items remaining.
		 */

		bool attemptedPickup = false;
		bool pickupAvailableOther = false;

		int totalItems = lootContainer->getContainerObjectsSize();
		if (totalItems < 1) return NOPICKUPITEMS;

		ContainerPermissions* contPerms = lootContainer->getContainerPermissionsForUpdate();
		if (contPerms == nullptr) {
			return NOPICKUPITEMS;
		}

		SceneObject* playerInventory = creature->getSlottedObject("inventory");
		if (playerInventory == nullptr) {
			return NOPICKUPITEMS;
		}

		// Check each loot item to see if the player owns it.
		for (int i = totalItems - 1; i >= 0; --i) {
			SceneObject* object = lootContainer->getContainerObject(i);
			if (object == nullptr) continue;

			ContainerPermissions* itemPerms = object->getContainerPermissionsForUpdate();
			if (itemPerms == nullptr) continue;

			//Check if player owns the loot item.
			uint64 itemOwnerID = itemPerms->getOwnerID();
			if (itemOwnerID == creature->getObjectID()) {

				// Attempt to transfer the item to the player.
				attemptedPickup = true;
				if (playerInventory->isContainerFullRecursive()) {
					StringIdChatParameter full("group", "you_are_full"); //"Your Inventory is full."
					creature->sendSystemMessage(full);
					return PICKEDANDREMAINING;
				}

				uint64 originalOwner = contPerms->getOwnerID();
				contPerms->setOwner(creature->getObjectID());
				TransactionLog trx(ai, creature, object, TrxCode::NPCLOOTCLAIM);

				if (creature->getZoneServer()->getObjectController()->transferObject(object, playerInventory, -1, true)) {
					itemPerms->clearDenyPermission("player", ContainerPermissions::OPEN);
					itemPerms->clearDenyPermission("player", ContainerPermissions::MOVECONTAINER);
					trx.commit();
				} else {
					trx.abort() << "Failed to transferObject to player";
				}

				contPerms->setOwner(originalOwner);

			} else if (itemOwnerID != 0)
				pickupAvailableOther = true;
		}

		//Determine which result code to return.
		if (attemptedPickup) {
			if (lootContainer->getContainerObjectsSize() > 0)
				return PICKEDANDREMAINING;
			else
				return PICKEDANDEMPTY;
		}

		if (pickupAvailableOther)
			return ITEMFOROTHER;

		return NOPICKUPITEMS;
	}
};
#endif //LOOTCOMMAND_H_