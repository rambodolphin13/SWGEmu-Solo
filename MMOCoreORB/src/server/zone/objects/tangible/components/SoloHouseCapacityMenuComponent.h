/*
 * SoloHouseCapacityMenuComponent.h
 *
 * Solo (goal 7, nge_tcg_capacity mod; Claude 2026-12-12): the three TCG house capacity items. Used from the owner's
 * inventory while standing inside a house they own, each raises that house's item limit once:
 *
 * - Beru Whitesun's Cookbook: +100 items (bit 1)
 * - Housecleaning Kit: +50 items (bit 2)
 * - Organizational Datapad: +100 items (bit 4)
 *
 * The bits are saved on the building (BuildingObject::soloCapacityItemsUsed) and the bonus is added in
 * BuildingObjectImplementation::getMaximumNumberOfPlayerItems(), on top of the stock limit (100 per lot, at most
 * 400), so a house can reach 650. The item is used up. The bonus stays with the building; a redeeded house loses it.
 *
 * Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOHOUSECAPACITYMENUCOMPONENT_H_
#define SOLOHOUSECAPACITYMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "templates/SharedObjectTemplate.h"

class SoloHouseCapacityMenuComponent : public TangibleObjectMenuComponent {
	static int itemBit(SceneObject* item, int& bonus) {
		SharedObjectTemplate* tpl = item->getObjectTemplate();

		if (tpl == nullptr)
			return 0;

		const String& path = tpl->getFullTemplateString();

		if (path.contains("house_capacity_beru_whitesuns_cookbook")) {
			bonus = 100;
			return 1;
		}

		if (path.contains("house_capacity_housecleaning_kit")) {
			bonus = 50;
			return 2;
		}

		if (path.contains("house_capacity_organizational_datapad")) {
			bonus = 100;
			return 4;
		}

		return 0;
	}

public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
		TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

		if (sceneObject->isASubChildOf(player))
			menuResponse->addRadialMenuItem(20, 3, "@ui_radial:item_use");
	}

	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
		if (selectedID != 20)
			return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

		if (player == nullptr || !player->isPlayerCreature() || !sceneObject->isASubChildOf(player))
			return 0;

		int bonus = 0;
		int bit = itemBit(sceneObject, bonus);

		if (bit == 0)
			return 0;

		ManagedReference<SceneObject*> root = player->getRootParent();

		if (root == nullptr || !root->isBuildingObject()) {
			player->sendSystemMessage("You must be inside a house you own to use this.");
			return 0;
		}

		BuildingObject* building = root.castTo<BuildingObject*>();

		if (building->isCivicStructure() || building->isGCWBase() || !building->isOwnerOf(player)) {
			player->sendSystemMessage("You must be inside a house you own to use this.");
			return 0;
		}

		Locker clocker(building, player);

		int used = building->getSoloCapacityItemsUsed();

		if (used & bit) {
			player->sendSystemMessage("This item has already been used in this structure.");
			return 0;
		}

		building->setSoloCapacityItemsUsed(used | bit);

		clocker.release();

		sceneObject->destroyObjectFromWorld(true);
		sceneObject->destroyObjectFromDatabase(true);

		player->sendSystemMessage("This structure can now hold " + String::valueOf(bonus) + " more items (" +
			String::valueOf((int)building->getMaximumNumberOfPlayerItems()) + " in all).");

		return 0;
	}
};

#endif /* SOLOHOUSECAPACITYMENUCOMPONENT_H_ */
