/*
 * BusinessTerminalMenuComponent.h
 *
 * Solo: the Business Terminal's radial menu (goal 5). The work is in BusinessManager.
 */

#ifndef BUSINESSTERMINALMENUCOMPONENT_H_
#define BUSINESSTERMINALMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"

class BusinessTerminalMenuComponent : public TangibleObjectMenuComponent {
public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const;
	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const;
};

class BusinessLicenseMenuComponent : public TangibleObjectMenuComponent {
public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const;
	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const;
};

#endif /* BUSINESSTERMINALMENUCOMPONENT_H_ */
