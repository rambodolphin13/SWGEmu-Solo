/*
		Solo: account companions in space. A companion whose character is a pilot flies its own ship as
		your wingman: an NPC ship of its ship's chassis (account_companion_<chassis>_tier<n>, see
		bin/scripts/ship_mobile/ships/account_companion_wingmen.lua) that follows you, attacks your target
		or whatever comes for you, and leaves when you land, log out or another task takes over.
*/

#ifndef COMPANIONWINGMANTASK_H_
#define COMPANIONWINGMANTASK_H_

#include "engine/engine.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/ship/ShipObject.h"
#include "server/zone/objects/ship/ShipTargetVector.h"
#include "server/zone/objects/ship/ai/ShipAiAgent.h"
#include "server/zone/managers/ship/ShipManager.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"
#include "server/ServerCore.h"
#include "server/zone/objects/tangible/threat/ThreatMap.h"
#include "server/zone/objects/tangible/threat/ThreatStates.h"

class CompanionWingmanTask : public Task {
public:
	struct Wingman {
		String name;
		String shipTemplate;
		uint64 agentID = 0;
		bool lost = false;

		// engine3 containers want these; never saved this way
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

private:
	ManagedWeakReference<CreatureObject*> ownerRef;
	Vector<Wingman> wingmen;
	uint32 token;
	int waits = 0;

	static const int INTERVAL_MS = 1000;
	static const int MAX_WAITS = 90;
	static constexpr float SPAWN_SPREAD = 80.f;
	static constexpr float REJOIN_RANGE = 3000.f;

public:
	CompanionWingmanTask(CreatureObject* owner, const Vector<Wingman>& list, uint32 token) : ownerRef(owner), wingmen(list), token(token) {
	}

	void start() {
		schedule(INTERVAL_MS);
	}

	void run() {
		ManagedReference<CreatureObject*> owner = ownerRef.get();
		auto manager = AccountCompanionManager::instance();

		if (owner == nullptr || !manager->isCurrentGunner(owner->getObjectID(), token)) {
			dismissAll(owner);
			return;
		}

		Zone* zone = owner->getZone();
		ManagedReference<SceneObject*> root = owner->getRootParent();

		if (zone == nullptr || root == nullptr || !root->isShipObject()) {
			if ((zone != nullptr && !zone->isSpaceZone()) || ++waits >= MAX_WAITS) {
				dismissAll(owner);
				return;
			}

			reschedule(INTERVAL_MS);
			return;
		}

		if (!zone->isSpaceZone()) {
			dismissAll(owner);
			return;
		}

		waits = 0;

		ManagedReference<ShipObject*> ship = root.castTo<ShipObject*>();
		bool anyLeft = false;

		for (int i = 0; i < wingmen.size(); ++i) {
			Wingman& wingman = wingmen.elementAt(i);

			if (wingman.lost)
				continue;

			ManagedReference<ShipAiAgent*> agent = getAgent(owner, wingman);

			if (agent == nullptr) {
				if (wingman.agentID == 0)
					agent = launch(owner, ship, wingman);

				if (agent == nullptr) {
					if (wingman.agentID != 0) {
						owner->sendSystemMessage(wingman.name + "'s ship is lost. " + wingman.name + " ejects safely and waits for you to land.");
						manager->removeWingman(wingman.agentID);
					}

					wingman.lost = true;
					continue;
				}
			}

			anyLeft = true;
			fly(owner, ship, agent);
		}

		if (anyLeft)
			reschedule(INTERVAL_MS);
	}

private:
	static ManagedReference<ShipAiAgent*> getAgent(CreatureObject* owner, const Wingman& wingman) {
		if (wingman.agentID == 0)
			return nullptr;

		auto zoneServer = ServerCore::getZoneServer();

		if (zoneServer == nullptr)
			return nullptr;

		ManagedReference<SceneObject*> object = zoneServer->getObject(wingman.agentID);

		if (object == nullptr || !object->isShipAiAgent() || object->getZone() == nullptr)
			return nullptr;

		ManagedReference<ShipAiAgent*> agent = object.castTo<ShipAiAgent*>();

		if (agent->isDestroying())
			return nullptr;

		return agent;
	}

	ManagedReference<ShipAiAgent*> launch(CreatureObject* owner, ShipObject* ship, Wingman& wingman) {
		auto shipManager = ShipManager::instance();
		Zone* spaceZone = ship->getZone();

		if (shipManager == nullptr || spaceZone == nullptr)
			return nullptr;

		ManagedReference<ShipAiAgent*> agent = shipManager->createAiShip(wingman.shipTemplate);

		if (agent == nullptr) {
			AccountCompanionManager::instance()->error() << "wingman: no ship agent template " << wingman.shipTemplate;
			return nullptr;
		}

		Locker alock(agent);

		agent->setCustomObjectName(wingman.name, false);
		agent->setShipFaction(ship->getShipFaction());
		agent->setDespawnOnNoPlayerInRange(false);

		Vector3 position = ship->getWorldPosition();
		position.setX(Math::clamp(-7999.f, position.getX() + (float) System::frandom(2.f * SPAWN_SPREAD) - SPAWN_SPREAD, 7999.f));
		position.setY(Math::clamp(-7999.f, position.getY() + (float) System::frandom(2.f * SPAWN_SPREAD) - SPAWN_SPREAD, 7999.f));
		position.setZ(Math::clamp(-7999.f, position.getZ() + (float) System::frandom(2.f * SPAWN_SPREAD) - SPAWN_SPREAD, 7999.f));

		agent->initializePosition(position.getX(), position.getZ(), position.getY());
		agent->setHomeLocation(position.getX(), position.getZ(), position.getY(), Quaternion::IDENTITY);
		agent->initializeTransform(position, Quaternion::IDENTITY);

		agent->setHyperspacing(true);

		if (!spaceZone->transferObject(agent, -1, true)) {
			agent->destroyObjectFromWorld(true);
			return nullptr;
		}

		agent->setHyperspacing(false);

		wingman.agentID = agent->getObjectID();
		AccountCompanionManager::instance()->addWingman(wingman.agentID, owner->getObjectID());

		agent->setFollowShipObject(ship);

		owner->sendSystemMessage(wingman.name + " flies alongside you as your wingman.");
		AccountCompanionManager::instance()->info(true) << owner->getFirstName() << ": " << wingman.name << " launches as wingman in " << wingman.shipTemplate;

		return agent;
	}

	// Your target if it may be attacked; otherwise the nearest ship that wants a fight with you
	static ManagedReference<ShipObject*> chooseTarget(CreatureObject* owner, ShipObject* ship, ShipAiAgent* agent) {
		auto zoneServer = owner->getZoneServer();

		if (zoneServer != nullptr && owner->getTargetID() != 0) {
			ManagedReference<SceneObject*> object = zoneServer->getObject(owner->getTargetID());

			if (object != nullptr && object->isShipObject() && object != ship && object != agent) {
				ManagedReference<ShipObject*> wanted = object.castTo<ShipObject*>();

				if (wanted->isAttackableBy(ship) && wanted->isAttackableBy(agent) && AccountCompanionManager::instance()->getWingmanOwner(wanted->getObjectID()) == 0)
					return wanted;
			}
		}

		auto targetVector = ship->getTargetVector();

		if (targetVector == nullptr)
			return nullptr;

		Vector<ManagedReference<ShipObject*> > nearby;
		targetVector->safeCopyTo(nearby);

		ManagedReference<ShipObject*> best;
		float bestDistance = 0;

		for (int i = 0; i < nearby.size(); ++i) {
			ShipObject* other = nearby.get(i);

			if (other == nullptr || other == ship || other == agent || !other->isAttackableBy(agent) || !other->isAggressiveTo(ship))
				continue;

			float distance = ship->getPosition().squaredDistanceTo(other->getPosition());

			if (best == nullptr || distance < bestDistance) {
				best = other;
				bestDistance = distance;
			}
		}

		return best;
	}

	static void fly(CreatureObject* owner, ShipObject* ship, ShipAiAgent* agent) {
		ManagedReference<ShipObject*> target = chooseTarget(owner, ship, agent);

		Locker alock(agent);

		// Its home moves with you, so it never "leashes" back to where it launched
		const Vector3& home = ship->getWorldPosition();
		agent->setHomeLocation(home.getX(), home.getZ(), home.getY(), Quaternion::IDENTITY);

		if (agent->getWorldPosition().squaredDistanceTo(home) > REJOIN_RANGE * REJOIN_RANGE && target == nullptr) {
			agent->setFollowShipObject(ship);
			return;
		}

		if (target != nullptr) {
			// Engage it the way NPC scripts make a ship fight something (LuaShipAiAgent::engageShipTarget):
			// it fights only ships on its threat or enemy list, so put the target on both
			agent->addEnemyShip(target->getObjectID());

			if (agent->getTargetShipObject().get() != target) {
				auto threatMap = agent->getThreatMap();
				Locker tlock(target, agent);

				if (threatMap != nullptr) {
					threatMap->addAggro(target, 50, 10 * 60 * 1000);
					threatMap->setThreatState(target, ThreatStates::TAUNTED, 10 * 60 * 1000, 10 * 60 * 1000);
				}

				agent->setDefender(target);
			}

			return;
		}

		if (agent->getMovementState() != ShipAiAgent::ATTACKING && agent->getMovementState() != ShipAiAgent::EVADING) {
			if (agent->getFollowShipObject().get() != ship)
				agent->setFollowShipObject(ship);
			else if (agent->getMovementState() != ShipAiAgent::FOLLOWING)
				agent->setMovementState(ShipAiAgent::FOLLOWING);
		}
	}

	void dismissAll(CreatureObject* owner) {
		for (int i = 0; i < wingmen.size(); ++i) {
			Wingman& wingman = wingmen.elementAt(i);

			if (wingman.agentID == 0)
				continue;

			AccountCompanionManager::instance()->removeWingman(wingman.agentID);

			ManagedReference<ShipAiAgent*> agent = getAgent(owner, wingman);

			if (agent != nullptr) {
				Locker alock(agent);
				agent->destroyObjectFromWorld(true);
			}

			wingman.agentID = 0;
		}
	}
};

#endif /* COMPANIONWINGMANTASK_H_ */
