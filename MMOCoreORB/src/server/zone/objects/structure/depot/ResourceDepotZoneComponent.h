/*
 * ResourceDepotZoneComponent.h
 *
 * Solo: when a Resource Depot enters its zone (placed, or loaded at server start) it starts its harvester
 * sweep and, the first time, puts a Depot Link in the owner's datapad.
 */

#ifndef RESOURCEDEPOTZONECOMPONENT_H_
#define RESOURCEDEPOTZONECOMPONENT_H_

#include "server/zone/objects/structure/components/StructureZoneComponent.h"

class ResourceDepotZoneComponent : public StructureZoneComponent {
public:
	void notifyInsertToZone(SceneObject* sceneObject, Zone* zone) const;
};

#endif /* RESOURCEDEPOTZONECOMPONENT_H_ */
