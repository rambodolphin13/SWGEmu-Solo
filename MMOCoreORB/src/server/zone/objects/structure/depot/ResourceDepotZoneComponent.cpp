/*
 * ResourceDepotZoneComponent.cpp
 */

#include "ResourceDepotZoneComponent.h"
#include "ResourceDepot.h"
#include "ResourceDepotDataComponent.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/creature/CreatureObject.h"

void ResourceDepotZoneComponent::notifyInsertToZone(SceneObject* sceneObject, Zone* zone) const {
	StructureZoneComponent::notifyInsertToZone(sceneObject, zone);

	if (sceneObject == nullptr || !sceneObject->isStructureObject())
		return;

	ManagedReference<StructureObject*> depot = cast<StructureObject*>(sceneObject);
	ResourceDepotDataComponent* data = ResourceDepot::getDepotData(depot);

	if (data == nullptr)
		return;

	// First sweep a minute after start, then every SWEEP_INTERVAL_MS.
	ResourceDepot::scheduleSweep(depot, 60 * 1000);

	if (data->getDepotLinkID() != 0)
		return;

	// Just placed: the owner is online. Hand out the link once the placement has settled.
	Core::getTaskManager()->scheduleTask([depot] () {
		ManagedReference<CreatureObject*> owner = depot->getOwnerCreatureObject();

		if (owner != nullptr && owner->isOnline())
			ResourceDepot::issueDepotLink(owner, depot);
	}, "ResourceDepotFirstLink", 3000);
}
