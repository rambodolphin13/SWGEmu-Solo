/*
		Solo: account companions in space. Companions that were out when you launched come aboard your
		ship; each takes one of its turrets and fires at your target, or at whatever comes for the ship.
		Works the turrets as an NPC ship does (ShipAiAgent::fireTurretAtTarget), paying capacitor energy
		as a player gunner does. Stops once you are back on the ground or another task takes over.
*/

#ifndef COMPANIONGUNNERTASK_H_
#define COMPANIONGUNNERTASK_H_

#include "engine/engine.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/ship/ShipObject.h"
#include "server/zone/objects/ship/ComponentSlots.h"
#include "server/zone/objects/ship/ShipTargetVector.h"
#include "server/zone/objects/ship/transform/SpaceMath.h"
#include "server/zone/managers/ship/ShipManager.h"
#include "server/zone/managers/spacecombat/SpaceCombatManager.h"
#include "server/zone/managers/spacecombat/projectile/ShipProjectile.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"

class CompanionGunnerTask : public Task {
	ManagedWeakReference<CreatureObject*> ownerRef;
	Vector<String> gunners; // names, one per turret, in turret order
	uint32 token;
	int waits = 0;
	int shots = 0;
	int misses = 0;

	static const int INTERVAL_MS = 1000;
	static const int MAX_WAITS = 90; // seconds to wait out a loading screen or hyperspace
	static const int MAX_TURRETS = 8;
	static constexpr float ACCURACY = 0.05f;

public:
	CompanionGunnerTask(CreatureObject* owner, const Vector<String>& names, uint32 token) : ownerRef(owner), gunners(names), token(token) {
	}

	void start() {
		schedule(INTERVAL_MS);
	}

	void run() {
		ManagedReference<CreatureObject*> owner = ownerRef.get();

		if (owner == nullptr || !AccountCompanionManager::instance()->isCurrentGunner(owner->getObjectID(), token))
			return;

		Zone* zone = owner->getZone();
		ManagedReference<SceneObject*> root = owner->getRootParent();

		if (zone == nullptr || root == nullptr || !root->isShipObject()) {
			if (zone != nullptr && !zone->isSpaceZone())
				return; // back on the ground: they come back out from there

			if (++waits < MAX_WAITS)
				reschedule(INTERVAL_MS);

			return;
		}

		if (!zone->isSpaceZone())
			return;

		waits = 0;

		ManagedReference<ShipObject*> ship = root.castTo<ShipObject*>();

		fire(owner, ship);

		reschedule(INTERVAL_MS);
	}

private:
	static bool isHostile(ShipObject* ship, ShipObject* other) {
		return other != nullptr && other != ship && other->isAttackableBy(ship) && (other->isAggressiveTo(ship) || ship->isAggressiveTo(other));
	}

	// Your target if it is a ship we may shoot; otherwise the nearest ship that wants a fight
	static ManagedReference<ShipObject*> chooseTarget(CreatureObject* owner, ShipObject* ship) {
		auto zoneServer = owner->getZoneServer();

		if (zoneServer != nullptr && owner->getTargetID() != 0) {
			ManagedReference<SceneObject*> object = zoneServer->getObject(owner->getTargetID());

			if (object != nullptr && object->isShipObject() && object != ship) {
				ManagedReference<ShipObject*> wanted = object.castTo<ShipObject*>();

				if (wanted->isAttackableBy(ship))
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

			if (!isHostile(ship, other))
				continue;

			float distance = ship->getPosition().squaredDistanceTo(other->getPosition());

			if (best == nullptr || distance < bestDistance) {
				best = other;
				bestDistance = distance;
			}
		}

		return best;
	}

	void fire(CreatureObject* owner, ShipObject* ship) {
		auto shipManager = ShipManager::instance();

		if (shipManager == nullptr)
			return;

		ManagedReference<ShipObject*> target = chooseTarget(owner, ship);

		if (target == nullptr)
			return;

		Locker slock(ship);
		Locker tlock(target, ship);

		int seat = 0;

		for (int weaponIndex = 0; weaponIndex < MAX_TURRETS && seat < gunners.size(); ++weaponIndex) {
			auto turretData = shipManager->getShipTurretData(ship->getShipChassisName(), weaponIndex);

			if (turretData == nullptr)
				continue;

			uint32 slot = Components::WEAPON_START + weaponIndex;

			// This turret has a companion at it, whether or not it can shoot right now
			++seat;

			if (fireTurret(ship, target, turretData, slot)) {
				if (shots++ == 0)
					AccountCompanionManager::instance()->info(true) << owner->getFirstName() << ": " << gunners.get(seat - 1) << " opens fire on " << target->getDisplayedName();
			} else if (misses++ == 0) {
				AccountCompanionManager::instance()->info(true) << owner->getFirstName() << ": " << gunners.get(seat - 1) << " can't fire turret " << weaponIndex << " at " << target->getDisplayedName() << " yet (range, arc, power or no weapon)";
			}
		}
	}

	static bool fireTurret(ShipObject* ship, ShipObject* target, const ShipTurretData* turretData, uint32 slot) {
		auto shipManager = ShipManager::instance();
		uint32 crc = ship->getShipComponentMap()->get(slot);

		if (crc == 0 || !ship->isComponentFunctional(slot))
			return false;

		auto projectileData = shipManager->getProjectileData(crc);

		if (projectileData == nullptr || projectileData->isMissile() || projectileData->isCountermeasure() || projectileData->isTractorBeam() || projectileData->isMiningLaser())
			return false;

		auto collisionData = shipManager->getCollisionData(ship);

		if (collisionData == nullptr)
			return false;

		const auto& slotName = Components::shipComponentSlotToString(slot);
		const auto& hardpoints = collisionData->getHardpoints(slotName);
		const auto& hardpoint = hardpoints.get(crc);

		const Matrix4& conjugateMatrix = *ship->getConjugateMatrix();
		const Matrix4& rotationMatrix = *ship->getRotationMatrix();
		const Vector3& shipPosition = ship->getPosition();
		const Vector3& hardpointPosition = hardpoint.getSphere().getCenter();

		Vector3 turretGlobal = SpaceMath::getGlobalVector(hardpointPosition, conjugateMatrix) + shipPosition;

		// Lead the target by the time the bolt takes to get there
		float distance = turretGlobal.distanceTo(target->getPosition());
		float time = Math::clamp(0.f, distance / Math::max(projectileData->getSpeed(), 1.f), 2.f);
		Vector3 targetPosition = SpaceMath::predictTransform(target->getCurrentTransform(), time);

		Vector3 targetGlobal = targetPosition - turretGlobal;

		if (targetGlobal.squaredLength() > projectileData->getRange() * projectileData->getRange())
			return false;

		Vector3 targetLocal = SpaceMath::getLocalVector(targetGlobal, rotationMatrix);

		const Matrix4* hardpointRotation = hardpoint.getRotation();

		if (hardpointRotation != nullptr)
			targetLocal = targetLocal * *hardpointRotation;

		float yaw = atan2(targetLocal.getX(), targetLocal.getZ());
		float pitch = atan2(-targetLocal.getY(), Math::sqrt(Math::sqr(targetLocal.getX()) + Math::sqr(targetLocal.getZ())));

		if (yaw < turretData->getMinYaw() * Math::DEG2RAD || yaw > turretData->getMaxYaw() * Math::DEG2RAD)
			return false;

		if (pitch < turretData->getMinPitch() * Math::DEG2RAD || pitch > turretData->getMaxPitch() * Math::DEG2RAD)
			return false;

		// Pay for the shot like a player gunner
		float energyPerShot = ship->getEnergyPerShotMap()->get(slot);

		if (energyPerShot > 0.f) {
			float energyEfficiency = Math::clamp(0.1f, ship->getComponentEnergyEfficiencyMap()->get(slot), 10.f);
			float cost = energyPerShot / energyEfficiency;
			float capacitor = ship->getCapacitorEnergy();

			if (capacitor < cost)
				return false;

			ship->setCapacitorEnergy(capacitor - cost, true);
		}

		float randomX = 1.f + ((System::frandom(2.f) - 1.f) * ACCURACY);
		float randomY = 1.f + ((System::frandom(2.f) - 1.f) * ACCURACY);
		float randomZ = 1.f + ((System::frandom(2.f) - 1.f) * ACCURACY);

		targetGlobal *= Vector3(randomX, randomY, randomZ);
		SpaceMath::qNormalize(targetGlobal);

		auto projectile = new ShipProjectile(ship, slot - Components::WEAPON_START, projectileData->getIndex(), 0, turretGlobal, targetGlobal * 7800.f, 500, 500, 1.f, System::getMiliTime());
		projectile->readProjectileData(projectileData);

		SpaceCombatManager::instance()->addProjectile(ship, projectile);

		return true;
	}
};

#endif /* COMPANIONGUNNERTASK_H_ */
