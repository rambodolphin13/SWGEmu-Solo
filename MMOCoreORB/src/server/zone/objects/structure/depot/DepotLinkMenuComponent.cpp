/*
 * DepotLinkMenuComponent.cpp
 */

#include "DepotLinkMenuComponent.h"
#include "ResourceDepot.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"

void DepotLinkMenuComponent::fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
	ObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

	menuResponse->addRadialMenuItem(ResourceDepot::LINK_MENU_VIEW, 3, "View depot stock");
	menuResponse->addRadialMenuItem(ResourceDepot::LINK_MENU_PLAN, 3, "Plan a factory run");
}

int DepotLinkMenuComponent::handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
	if (selectedID != ResourceDepot::LINK_MENU_VIEW && selectedID != ResourceDepot::LINK_MENU_PLAN)
		return ObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

	ManagedReference<StructureObject*> depot = ResourceDepot::getDepotFromLink(sceneObject);

	if (depot == nullptr) {
		player->sendSystemMessage("This link's depot no longer exists.");
		return 0;
	}

	if (!ResourceDepot::canUse(player, depot)) {
		player->sendSystemMessage("Only the depot's administrators can use it.");
		return 0;
	}

	if (selectedID == ResourceDepot::LINK_MENU_PLAN)
		ResourceDepot::sendPlanPicker(player, depot, sceneObject, true);
	else
		ResourceDepot::sendStock(player, depot, sceneObject, true);

	return 0;
}
