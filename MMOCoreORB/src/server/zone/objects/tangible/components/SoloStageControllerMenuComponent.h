/*
 * SoloStageControllerMenuComponent.h
 *
 * Solo (goal 7, nge_stage mod; Claude 2026-12-12, design docs/cu-nge/STAGE-EFFECTS.md): NGE's Stage Controller.
 * Placed in a room of a structure, its radial menu works the stage machines placed in the same room:
 *
 * - Fog: start / stop. The fog effect plays at every Fog Machine and repeats until stopped (at most 10 minutes).
 * - Smoke: small / medium / large burst at every Stage Smoke Machine.
 * - Pyro: small / medium / large fire jets, or a finale explosion, at every Stage Pyrotechnic Machine.
 * - Backdrop: next / previous / off. The Backdrop Generator shows one of the 20 holographic backdrops at its own
 *   spot. The hologram is a temporary object (not saved, can't be picked up): it goes on "off", "Stop all" or a
 *   server restart.
 * - Stop all: stops the fog and removes the backdrop.
 *
 * Only the structure's owner and its admins can use it. The effects are the pre-CU client's own (party droid fog,
 * entertainer smoke bombs and fire jets) plus NGE's stage_controller_explosion_1.cef, shipped in the mod.
 * At most 8 machines of a kind answer; bursts share a 3 second cooldown per player.
 *
 * Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOSTAGECONTROLLERMENUCOMPONENT_H_
#define SOLOSTAGECONTROLLERMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/objects/cell/CellObject.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "server/zone/managers/radial/RadialOptions.h"
#include "server/zone/ZoneServer.h"
#include "templates/SharedObjectTemplate.h"

namespace SoloStage {
	enum Menu : uint8 {
		FOG = RadialOptions::SERVER_MENU1,
		SMOKE = RadialOptions::SERVER_MENU2,
		PYRO = RadialOptions::SERVER_MENU3,
		BACKDROP = RadialOptions::SERVER_MENU4,
		STOP_ALL = RadialOptions::SERVER_MENU5,
		FOG_START = RadialOptions::SERVER_MENU6,
		FOG_STOP = RadialOptions::SERVER_MENU7,
		// 190-199 are free on furniture (the droid effects module uses them on droids only)
		SMOKE_1 = 190,
		SMOKE_2 = 191,
		SMOKE_3 = 192,
		PYRO_1 = 193,
		PYRO_2 = 194,
		PYRO_3 = 195,
		PYRO_FINALE = 196,
		BACKDROP_NEXT = 197,
		BACKDROP_PREVIOUS = 198,
		BACKDROP_OFF = 199,
	};

	static const int MAX_MACHINES = 8;
	static const int FOG_REPEAT_MS = 8000;
	static const int FOG_MAX_MS = 10 * 60 * 1000;
	static const int BACKDROP_COUNT = 20;
	static constexpr const char* FOG_TASK = "solo_stage_fog";

	static const char* const FOG_MACHINE = "/stage_fog_machine.iff";
	static const char* const SMOKE_MACHINE = "/stage_smoke_machine.iff";
	static const char* const PYRO_MACHINE = "/stage_pyro_machine.iff";
	static const char* const GENERATOR = "/stage_backdrop_generator.iff";
	static const char* const BACKDROP_PART = "/stage_generated_backdrop_";

	inline String templatePath(SceneObject* obj) {
		SharedObjectTemplate* tpl = obj == nullptr ? nullptr : obj->getObjectTemplate();
		return tpl == nullptr ? String() : tpl->getFullTemplateString();
	}

	// 0-9: stage_generated_backdrop_01-10, 10-19: stage_generated_backdrop_wide_01-10
	inline String backdropTemplate(int index) {
		StringBuffer s;
		s << "object/tangible/item/entertainer_console/stage_generated_backdrop_";

		if (index >= 10)
			s << "wide_";

		int n = index % 10 + 1;
		s << (n < 10 ? "0" : "") << n << ".iff";

		return s.toString();
	}

	inline int backdropIndex(const String& path) {
		for (int i = 0; i < BACKDROP_COUNT; i++) {
			if (path == backdropTemplate(i))
				return i;
		}

		return -1;
	}

	// The machines of one kind in the controller's room (up to MAX_MACHINES).
	inline void findInCell(SceneObject* controller, const char* suffix, Vector<ManagedReference<SceneObject*>>& found) {
		ManagedReference<SceneObject*> cell = controller->getParent().get();

		if (cell == nullptr || !cell->isCellObject())
			return;

		for (int i = 0; i < cell->getContainerObjectsSize() && found.size() < MAX_MACHINES; i++) {
			ManagedReference<SceneObject*> obj = cell->getContainerObject(i);

			if (obj != nullptr && templatePath(obj).endsWith(suffix))
				found.add(obj);
		}
	}

	inline int playAt(SceneObject* controller, const char* suffix, const String& effect) {
		Vector<ManagedReference<SceneObject*>> machines;
		findInCell(controller, suffix, machines);

		for (int i = 0; i < machines.size(); i++)
			machines.get(i)->playEffect(effect, "");

		return machines.size();
	}

	// Our temporary holograms in the controller's room: not persistent, a backdrop template.
	inline void findHolograms(SceneObject* controller, Vector<ManagedReference<SceneObject*>>& found) {
		ManagedReference<SceneObject*> cell = controller->getParent().get();

		if (cell == nullptr || !cell->isCellObject())
			return;

		for (int i = 0; i < cell->getContainerObjectsSize(); i++) {
			ManagedReference<SceneObject*> obj = cell->getContainerObject(i);

			if (obj != nullptr && !obj->isPersistent() && templatePath(obj).indexOf(BACKDROP_PART) != -1)
				found.add(obj);
		}
	}

	class FogTask : public Task {
		ManagedWeakReference<SceneObject*> controllerRef;
		Time started;

	public:
		FogTask(SceneObject* controller) : controllerRef(controller) {
			started.updateToCurrentTime();
		}

		void run() {
			ManagedReference<SceneObject*> controller = controllerRef.get();

			if (controller == nullptr)
				return;

			Locker locker(controller);

			int played = playAt(controller, FOG_MACHINE, "clienteffect/droid_effect_fog_machine.cef");

			if (played == 0 || started.miliDifference() > FOG_MAX_MS) {
				controller->removePendingTask(FOG_TASK);
				return;
			}

			reschedule(FOG_REPEAT_MS);
		}
	};
}

class SoloStageControllerMenuComponent : public TangibleObjectMenuComponent {
	// The structure the controller stands in, if the player may use it; otherwise tells the player why not.
	static BuildingObject* usableBuilding(SceneObject* controller, CreatureObject* player, bool quiet) {
		ManagedReference<SceneObject*> cell = controller->getParent().get();
		ManagedReference<SceneObject*> root = controller->getRootParent();

		if (cell == nullptr || !cell->isCellObject() || root == nullptr || !root->isBuildingObject()) {
			if (!quiet)
				player->sendSystemMessage("Place the stage controller inside a structure to use it.");

			return nullptr;
		}

		BuildingObject* building = root.castTo<BuildingObject*>();

		if (!building->isOnAdminList(player)) {
			if (!quiet)
				player->sendSystemMessage("Only the structure's owner and its admins can use the stage controller.");

			return nullptr;
		}

		return building;
	}

	static void report(CreatureObject* player, int count, const char* machine, const char* done) {
		StringBuffer msg;

		if (count == 0)
			msg << "There is no " << machine << " in this room.";
		else
			msg << done << " (" << count << " " << machine << (count == 1 ? "" : "s") << ").";

		player->sendSystemMessage(msg.toString());
	}

	static bool burstReady(CreatureObject* player) {
		if (!player->checkCooldownRecovery("solo_stage")) {
			player->sendSystemMessage("The stage machines are still recharging.");
			return false;
		}

		player->addCooldown("solo_stage", 3000);
		return true;
	}

	static void removeHolograms(SceneObject* controller) {
		Vector<ManagedReference<SceneObject*>> holograms;
		SoloStage::findHolograms(controller, holograms);

		for (int i = 0; i < holograms.size(); i++) {
			SceneObject* holo = holograms.get(i);
			Locker hlocker(holo, controller);
			holo->destroyObjectFromWorld(true);
		}
	}

	static void backdrop(SceneObject* controller, CreatureObject* player, int step) {
		using namespace SoloStage;

		Vector<ManagedReference<SceneObject*>> generators;
		findInCell(controller, GENERATOR, generators);

		if (generators.size() == 0) {
			player->sendSystemMessage("There is no backdrop generator in this room.");
			return;
		}

		Vector<ManagedReference<SceneObject*>> holograms;
		findHolograms(controller, holograms);

		int current = holograms.size() > 0 ? backdropIndex(templatePath(holograms.get(0))) : -1;
		int next = current < 0 ? (step > 0 ? 0 : BACKDROP_COUNT - 1) : (current + step + BACKDROP_COUNT) % BACKDROP_COUNT;

		removeHolograms(controller);

		SceneObject* generator = generators.get(0);
		ManagedReference<SceneObject*> cell = generator->getParent().get();
		ZoneServer* zoneServer = controller->getZoneServer();

		if (cell == nullptr || zoneServer == nullptr)
			return;

		ManagedReference<SceneObject*> holo = zoneServer->createObject(backdropTemplate(next).hashCode(), 0);

		if (holo == nullptr) {
			player->sendSystemMessage("The backdrop generator could not project that backdrop.");
			return;
		}

		Locker hlocker(holo.get(), controller);

		holo->initializePosition(generator->getPositionX(), generator->getPositionZ(), generator->getPositionY());
		holo->setDirection(*generator->getDirection());

		// Not movable by anyone, owner included (as image design does for hair).
		holo->setContainerInheritPermissionsFromParent(false);
		holo->setContainerDenyPermission("owner", ContainerPermissions::MOVECONTAINER);
		holo->setContainerDefaultDenyPermission(ContainerPermissions::MOVECONTAINER);

		cell->broadcastObject(holo, true);
		cell->transferObject(holo, -1, true);

		StringBuffer msg;
		msg << "Backdrop " << (next + 1) << " of " << BACKDROP_COUNT << " is showing.";
		player->sendSystemMessage(msg.toString());
	}

public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
		using namespace SoloStage;

		TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

		if (usableBuilding(sceneObject, player, true) == nullptr)
			return;

		menuResponse->addRadialMenuItem(FOG, 3, "Fog");
		menuResponse->addRadialMenuItemToRadialID(FOG, FOG_START, 3, "Start fog");
		menuResponse->addRadialMenuItemToRadialID(FOG, FOG_STOP, 3, "Stop fog");

		menuResponse->addRadialMenuItem(SMOKE, 3, "Smoke");
		menuResponse->addRadialMenuItemToRadialID(SMOKE, SMOKE_1, 3, "Small smoke burst");
		menuResponse->addRadialMenuItemToRadialID(SMOKE, SMOKE_2, 3, "Medium smoke burst");
		menuResponse->addRadialMenuItemToRadialID(SMOKE, SMOKE_3, 3, "Large smoke burst");

		menuResponse->addRadialMenuItem(PYRO, 3, "Pyrotechnics");
		menuResponse->addRadialMenuItemToRadialID(PYRO, PYRO_1, 3, "Small fire jets");
		menuResponse->addRadialMenuItemToRadialID(PYRO, PYRO_2, 3, "Medium fire jets");
		menuResponse->addRadialMenuItemToRadialID(PYRO, PYRO_3, 3, "Large fire jets");
		menuResponse->addRadialMenuItemToRadialID(PYRO, PYRO_FINALE, 3, "Finale");

		menuResponse->addRadialMenuItem(BACKDROP, 3, "Backdrop");
		menuResponse->addRadialMenuItemToRadialID(BACKDROP, BACKDROP_NEXT, 3, "Next backdrop");
		menuResponse->addRadialMenuItemToRadialID(BACKDROP, BACKDROP_PREVIOUS, 3, "Previous backdrop");
		menuResponse->addRadialMenuItemToRadialID(BACKDROP, BACKDROP_OFF, 3, "Backdrop off");

		menuResponse->addRadialMenuItem(STOP_ALL, 3, "Stop all stage effects");
	}

	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
		using namespace SoloStage;

		switch (selectedID) {
		case FOG: case FOG_START: case FOG_STOP: case SMOKE: case SMOKE_1: case SMOKE_2: case SMOKE_3:
		case PYRO: case PYRO_1: case PYRO_2: case PYRO_3: case PYRO_FINALE:
		case BACKDROP: case BACKDROP_NEXT: case BACKDROP_PREVIOUS: case BACKDROP_OFF: case STOP_ALL:
			break;
		default:
			return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);
		}

		if (player == nullptr || !player->isPlayerCreature() || usableBuilding(sceneObject, player, false) == nullptr)
			return 0;

		switch (selectedID) {
		case FOG:
		case FOG_START: {
			if (selectedID == FOG && sceneObject->containsPendingTask(FOG_TASK)) {
				sceneObject->removePendingTask(FOG_TASK);
				player->sendSystemMessage("The fog machines are stopped.");
				break;
			}

			if (sceneObject->containsPendingTask(FOG_TASK)) {
				player->sendSystemMessage("The fog machines are already running.");
				break;
			}

			Vector<ManagedReference<SceneObject*>> machines;
			findInCell(sceneObject, FOG_MACHINE, machines);

			if (machines.size() > 0)
				sceneObject->addPendingTask(FOG_TASK, new FogTask(sceneObject), 0);

			report(player, machines.size(), "fog machine", "The fog machines are running");
			break;
		}
		case FOG_STOP:
			if (sceneObject->containsPendingTask(FOG_TASK)) {
				sceneObject->removePendingTask(FOG_TASK);
				player->sendSystemMessage("The fog machines are stopped.");
			} else {
				player->sendSystemMessage("The fog machines are not running.");
			}
			break;
		case SMOKE: case SMOKE_1: case SMOKE_2: case SMOKE_3: {
			if (!burstReady(player))
				break;

			int level = selectedID == SMOKE_1 ? 1 : selectedID == SMOKE_3 ? 3 : 2;
			int n = playAt(sceneObject, SMOKE_MACHINE, String("clienteffect/entertainer_smoke_bomb_level_") + String::valueOf(level) + ".cef");
			report(player, n, "smoke machine", "Smoke burst");
			break;
		}
		case PYRO: case PYRO_1: case PYRO_2: case PYRO_3: case PYRO_FINALE: {
			if (!burstReady(player))
				break;

			String effect = "clienteffect/stage_controller_explosion_1.cef";

			if (selectedID != PYRO_FINALE) {
				int level = selectedID == PYRO_1 ? 1 : selectedID == PYRO_3 ? 3 : 2;
				effect = String("clienteffect/entertainer_fire_jets_level_") + String::valueOf(level) + ".cef";
			}

			int n = playAt(sceneObject, PYRO_MACHINE, effect);
			report(player, n, "pyrotechnic machine", selectedID == PYRO_FINALE ? "Finale" : "Fire jets");
			break;
		}
		case BACKDROP: case BACKDROP_NEXT:
			backdrop(sceneObject, player, 1);
			break;
		case BACKDROP_PREVIOUS:
			backdrop(sceneObject, player, -1);
			break;
		case BACKDROP_OFF: {
			Vector<ManagedReference<SceneObject*>> holograms;
			findHolograms(sceneObject, holograms);
			removeHolograms(sceneObject);
			player->sendSystemMessage(holograms.size() > 0 ? "The backdrop is off." : "No backdrop is showing.");
			break;
		}
		case STOP_ALL:
			sceneObject->removePendingTask(FOG_TASK);
			removeHolograms(sceneObject);
			player->sendSystemMessage("All stage effects are stopped.");
			break;
		}

		return 0;
	}
};

#endif /* SOLOSTAGECONTROLLERMENUCOMPONENT_H_ */
