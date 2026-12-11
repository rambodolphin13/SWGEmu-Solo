/*
 * BusinessTerminalMenuComponent.cpp
 */

#include "BusinessTerminalMenuComponent.h"
#include "BusinessManager.h"
#include "BusinessDataComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"

void BusinessTerminalMenuComponent::fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
	TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

	BusinessDataComponent* data = BusinessManager::getBusinessData(sceneObject);

	if (data == nullptr || !data->isFounded())
		return;

	menuResponse->addRadialMenuItem(BusinessManager::MENU_OVERVIEW, 3, "Business overview");
	BusinessManager::instance()->fillTerminalMenu(sceneObject, menuResponse, player);
}

int BusinessTerminalMenuComponent::handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
	if (BusinessManager::instance()->handleTerminalMenu(sceneObject, player, selectedID) == 0)
		return 0;

	return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);
}

void BusinessLicenseMenuComponent::fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
	TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

	menuResponse->addRadialMenuItem(20, 3, "Found a business here");
}

int BusinessLicenseMenuComponent::handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
	if (selectedID != 20)
		return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

	ManagedReference<SceneObject*> inventory = player->getSlottedObject("inventory");

	if (inventory == nullptr || sceneObject->getParent().get() != inventory) {
		player->sendSystemMessage("The license must be in your inventory.");
		return 0;
	}

	BusinessManager::instance()->useLicense(player, sceneObject);

	return 0;
}
