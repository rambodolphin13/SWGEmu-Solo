/*
 * SoloGreeterZoneComponent.h
 *
 * Solo (goal 7, nge_tcg_npcs mod; Claude 2026-12-12): a TCG greeter ("Employment Terminal: Jawa Greeter" and so on).
 * Placed in a room of a building, the terminal brings out its greeter NPC beside it (creature template
 * "solo_greeter_<kind>"), whenever the terminal is in the world: when it is dropped in a room and when the building
 * loads. The NPC is not saved; it goes when the terminal is picked up. It welcomes each player who comes within
 * 8 m, at most once every 10 minutes per player. Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOGREETERZONECOMPONENT_H_
#define SOLOGREETERZONECOMPONENT_H_

#include "server/zone/objects/scene/components/GroundZoneComponent.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/managers/creature/CreatureManager.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/ai/AiAgent.h"
#include "server/zone/objects/cell/CellObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/chat/ChatManager.h"
#include "server/zone/CloseObjectsVector.h"

class SoloGreeterTask : public Task {
	ManagedWeakReference<SceneObject*> terminal;
	ManagedWeakReference<CreatureObject*> greeter;
	uint64 cellID;
	VectorMap<uint64, uint64> lastGreet;
	bool housePet;   // a TCG house pet: wanders near its deed instead of greeting
	Vector3 home;
	int ticks;

public:
	SoloGreeterTask(SceneObject* term, CreatureObject* npc, uint64 cell, bool pet = false) : terminal(term), greeter(npc), cellID(cell), housePet(pet), ticks(0) {
		home = npc->getPosition();
	}

	static Mutex& registryMutex() {
		static Mutex mutex;
		return mutex;
	}

	static HashTable<uint64, Reference<SoloGreeterTask*> >& registry() {
		static HashTable<uint64, Reference<SoloGreeterTask*> > table;
		return table;
	}

	static Reference<SoloGreeterTask*> find(uint64 terminalID) {
		Locker locker(&registryMutex());
		return registry().get(terminalID);
	}

	void despawn(uint64 terminalID) {
		{
			Locker locker(&registryMutex());

			if (registry().get(terminalID) == this)
				registry().remove(terminalID);
		}

		ManagedReference<CreatureObject*> npc = greeter.get();

		if (npc != nullptr) {
			Core::getTaskManager()->executeTask([npc] () {
				Locker locker(npc);
				npc->destroyObjectFromWorld(true);
			}, "SoloGreeterDespawnLambda");
		}

		greeter = nullptr;
	}

	void run() {
		ManagedReference<SceneObject*> term = terminal.get();
		ManagedReference<CreatureObject*> npc = greeter.get();

		if (term == nullptr) {
			{
				Locker locker(&registryMutex());
				HashTableIterator<uint64, Reference<SoloGreeterTask*> > iter = registry().iterator();
				Vector<uint64> stale;

				while (iter.hasNext()) {
					uint64 key;
					Reference<SoloGreeterTask*> value;
					iter.getNextKeyAndValue(key, value);

					if (value == this)
						stale.add(key);
				}

				for (int i = 0; i < stale.size(); ++i)
					registry().remove(stale.get(i));
			}

			if (npc != nullptr) {
				Locker locker(npc);
				npc->destroyObjectFromWorld(true);
			}

			return;
		}

		uint64 terminalID = term->getObjectID();

		if (npc == nullptr || term->getZone() == nullptr || term->getParentID() != cellID || npc->getZone() == nullptr) {
			despawn(terminalID);
			return;
		}

		if (housePet) {
			// every 15 s or so, a new spot within 2.5 m of where it came out; in a building the AI walks home
			if (++ticks % 5 == 0 && npc->isAiAgent()) {
				ManagedReference<CellObject*> cell = npc->getParent().get().castTo<CellObject*>();
				float angle = System::random(359) * Math::DEG2RAD;
				float dist = System::random(250) / 100.f;
				AiAgent* agent = npc->asAiAgent();
				Locker locker(agent);
				agent->setHomeLocation(home.getX() + Math::sin(angle) * dist, home.getZ(), home.getY() + Math::cos(angle) * dist, cell);
			}

			reschedule(3000);
			return;
		}

		Zone* zone = npc->getZone();
		ChatManager* chatManager = zone->getZoneServer()->getChatManager();

		CloseObjectsVector* vec = (CloseObjectsVector*) npc->getCloseObjects();
		SortedVector<TreeEntry*> closeObjects(50, 50);

		if (vec != nullptr)
			vec->safeCopyReceiversTo(closeObjects, CloseObjectsVector::PLAYERTYPE);

		ManagedReference<SceneObject*> root = term->getRootParent();
		String ownerName;

		if (root != nullptr && root->isBuildingObject()) {
			ManagedReference<CreatureObject*> owner = cast<BuildingObject*>(root.get())->getOwnerCreatureObject();

			if (owner != nullptr)
				ownerName = owner->getFirstName();
		}

		uint64 now = Time().getMikroTime() / 1000;

		for (int i = 0; i < closeObjects.size(); ++i) {
			SceneObject* obj = static_cast<SceneObject*>(closeObjects.getUnsafe(i));

			if (obj == nullptr || !obj->isPlayerCreature() || !npc->isInRange(obj, 8.f))
				continue;

			uint64 id = obj->getObjectID();

			if (lastGreet.contains(id) && now - lastGreet.get(id) < 10 * 60 * 1000)
				continue;

			lastGreet.put(id, now);

			CreatureObject* visitor = cast<CreatureObject*>(obj);
			String text = "Welcome, " + visitor->getFirstName() + "!";

			if (!ownerName.isEmpty())
				text = "Welcome to " + ownerName + "'s place, " + visitor->getFirstName() + "!";

			Locker locker(npc);
			chatManager->broadcastChatMessage(npc, UnicodeString(text), id, 0, 0);
		}

		reschedule(3000);
	}
};

class SoloGreeterZoneComponent : public GroundZoneComponent {
public:
	void notifyInsertToZone(SceneObject* sceneObject, Zone* zone) const {
		GroundZoneComponent::notifyInsertToZone(sceneObject, zone);

		if (zone == nullptr)
			return;

		ManagedReference<SceneObject*> cell = sceneObject->getParent().get();

		if (cell == nullptr || !cell->isCellObject())
			return; // only in a room of a building

		uint64 terminalID = sceneObject->getObjectID();
		Reference<SoloGreeterTask*> old = SoloGreeterTask::find(terminalID);

		if (old != nullptr)
			old->despawn(terminalID);

		// object/tangible/tcg/seriesN/greeter_deed_<kind>.iff -> creature template solo_greeter_<kind>
		// object/tangible/tcg/seriesN/creature_pet_deed_<kind>.iff -> solo_house_pet_<kind> (goal 7, nge_tcg_items)
		String path = sceneObject->getObjectTemplate()->getFullTemplateString();
		int at = path.indexOf("greeter_deed_");
		int petAt = path.indexOf("creature_pet_deed_");
		bool housePet = petAt >= 0;

		if ((at < 0 && !housePet) || !path.endsWith(".iff"))
			return;

		String kind = housePet ? path.subString(petAt + 18, path.length() - 4) : path.subString(at + 13, path.length() - 4);
		String creatureTemplate = (housePet ? "solo_house_pet_" : "solo_greeter_") + kind;

		// spawn outside this call: the building is locked here, and the spawn locks the cell and the new creature
		ManagedReference<SceneObject*> terminal = sceneObject;
		ManagedReference<Zone*> zoneRef = zone;
		uint64 cellID = cell->getObjectID();

		Core::getTaskManager()->executeTask([terminal, zoneRef, cellID, terminalID, creatureTemplate, housePet] () {
			if (terminal->getZone() != zoneRef || terminal->getParentID() != cellID || SoloGreeterTask::find(terminalID) != nullptr)
				return;

			float angle = terminal->getDirection()->getRadians();
			float x = terminal->getPositionX() + Math::sin(angle);
			float y = terminal->getPositionY() + Math::cos(angle);

			CreatureObject* npc = zoneRef->getCreatureManager()->spawnCreature(creatureTemplate.hashCode(), 0, x, terminal->getPositionZ(), y, cellID);

			if (npc == nullptr) {
				terminal->error() << "no greeter creature template " << creatureTemplate;
				return;
			}

			{
				Locker npcLocker(npc);
				npc->updateDirection(angle); // stand in front of the terminal, facing the same way (into the room)
			}

			Reference<SoloGreeterTask*> task = new SoloGreeterTask(terminal, npc, cellID, housePet);

			{
				Locker locker(&SoloGreeterTask::registryMutex());
				SoloGreeterTask::registry().put(terminalID, task);
			}

			task->schedule(3000);
		}, "SoloGreeterSpawnLambda");
	}

	void notifyRemoveFromZone(SceneObject* sceneObject) const {
		Reference<SoloGreeterTask*> task = SoloGreeterTask::find(sceneObject->getObjectID());

		if (task != nullptr)
			task->despawn(sceneObject->getObjectID());

		GroundZoneComponent::notifyRemoveFromZone(sceneObject);
	}
};

#endif /* SOLOGREETERZONECOMPONENT_H_ */
