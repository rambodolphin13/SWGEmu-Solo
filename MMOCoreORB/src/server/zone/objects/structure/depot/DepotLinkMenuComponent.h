/*
 * DepotLinkMenuComponent.h
 *
 * Solo: the datapad Depot Link. "Use" shows the depot's stock from anywhere (view only).
 */

#ifndef DEPOTLINKMENUCOMPONENT_H_
#define DEPOTLINKMENUCOMPONENT_H_

#include "server/zone/objects/scene/components/ObjectMenuComponent.h"

class DepotLinkMenuComponent : public ObjectMenuComponent {
public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const;
	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const;
};

#endif /* DEPOTLINKMENUCOMPONENT_H_ */
