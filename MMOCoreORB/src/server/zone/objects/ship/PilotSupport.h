#pragma once
#include "server/zone/CloseObjectsVector.h"
#include "server/zone/objects/ship/PilotEffects.h"
#include "server/zone/objects/ship/ComponentSlots.h"
#include "server/zone/objects/ship/ShipComponentFlag.h"
#include "server/zone/objects/ship/ShipDeltaVector.h"
#include "server/zone/objects/ship/ShipObject.h"
#include "server/zone/objects/area/space/NebulaArea.h"
#include "server/zone/managers/ship/ShipManager.h"
#include "server/zone/objects/tangible/threat/ThreatMap.h"
#include "server/zone/objects/tangible/threat/ThreatStates.h"
#include <cmath>
#include <vector>

namespace PilotSpecial {
	enum class Kind {
		ethrust, eshields, eweapons, iffscramble, vrepair, vrepairother, jstart1, jstart2, jstart3, epulse1, epulse2, epulse3, nblast, bstrike1, bstrike2, bstrike3, ptrap1, ptrap2, inspacerepair, inspacereload, inspacerr
	};

	inline bool atControls(CreatureObject* pilot, ShipObject* ship) {
		auto zone = ship->getZone();
		return zone && zone->isSpaceZone() && ship->isPlayerShip() && !ship->isPobShip() &&
			pilot->isPilotingShip() && ship->getPilot() == pilot && !ship->isDestroying() &&
			!ship->isHyperspacing() && !ship->isShipDocking();
	}

	inline bool nearby(ShipObject* ship, ShipObject* other, float range) {
		return other && other != ship && !other->isDestroying() && ship->getZone() != nullptr &&
			ship->getZone() == other->getZone() && ship->isInRange3d(other, range);
	}

	inline bool friendly(ShipObject* ship, ShipObject* other) {
		if (!nearby(ship, other, 500.f) || !other->isPlayerShip() || other->getPilot() == nullptr)
			return false;
		auto a = ship->getShipFaction();
		auto b = other->getShipFaction();
		return (a == b || !a || !b) && !other->isAggressiveTo(ship) && !ship->isAggressiveTo(other);
	}

	inline void shipsAround(ShipObject* ship, float range, Vector<ManagedReference<ShipObject*>>& ships) {
		auto close = ship->getCloseObjects();
		if (!close)
			return;
		SortedVector<ManagedReference<TreeEntry*>> objects;
		close->safeCopyTo(objects);
		for (int i = 0; i < objects.size(); ++i) {
			auto entry = objects.get(i).castTo<ShipObject*>();
			if (nearby(ship, entry, range))
				ships.add(entry);
		}
	}

	inline bool inNebula(ShipObject* ship) {
		auto areas = ship->getActiveAreas();
		for (int i = 0; areas && i < areas->size(); ++i) {
			if (dynamic_cast<NebulaArea*>(areas->get(i).get()) != nullptr)
				return true;
		}
		return false;
	}

	inline void restorePart(ShipObject* ship, int slot, float health, ShipDeltaVector* delta) {
		if (ship->hasComponentFlag(slot, ShipComponentFlag::DEMOLISHED))
			ship->setComponentCRC(slot, ship->getShipComponentMap()->get(slot), nullptr, DeltaMapCommands::SET, delta);
		unsigned flags = ShipComponentFlag::DEMOLISHED;
		if (!ship->hasComponentFlag(slot, ShipComponentFlag::DISABLED_NEEDS_POWER))
			flags |= ShipComponentFlag::DISABLED;
		ship->removeComponentFlag(slot, flags, false, delta);
		ship->setComponentHitpoints(slot, health, nullptr, DeltaMapCommands::SET, delta);
	}

	// Balance percentages, not raw points. Never destroy a donor or generate HP.
	inline bool redistribute(ShipObject* target) {
		auto hp = target->getCurrentHitpointsMap();
		auto max = target->getMaxHitpointsMap();
		int worst = -1;
		float low = 1.f, total = 0, capacity = 0;
		for (int i = 0; i < Components::SIZE; ++i) {
			if (!target->isComponentInstalled(i) || max->get(i) <= 0)
				continue;
			total += hp->get(i);
			capacity += max->get(i);
			float ratio = hp->get(i) / max->get(i);
			if (ratio < low) {
				worst = i;
				low = ratio;
			}
		}
		if (worst < 0 || capacity <= 0)
			return false;
		float average = Math::min(1.f, total / capacity);
		float need = (average - low) * max->get(worst);
		float available = 0;
		for (int i = 0; i < Components::SIZE; ++i)
			if (target->isComponentInstalled(i) && max->get(i) > 0)
				available += Math::max(0.f, hp->get(i) - Math::max(1.f, max->get(i) * average));

		float moved = Math::min(need, available);
		if (moved < 0.01f)
			return false;
		auto delta = target->getDeltaVector();
		for (int i = 0; i < Components::SIZE; ++i) {
			if (!target->isComponentInstalled(i) || max->get(i) <= 0)
				continue;
			float spare = hp->get(i) - Math::max(1.f, max->get(i) * average);
			if (spare > 0)
				target->setComponentHitpoints(i, hp->get(i) - spare * moved / available, nullptr, DeltaMapCommands::SET, delta);
		}
		restorePart(target, worst, hp->get(worst) + moved, delta);
		target->updateActualEngineValues(false, delta);
		if (delta)
			delta->sendMessages(target);
		return true;
	}

	inline bool jumpStart(ShipObject* ship, ShipObject* target, int level) {
		float cap = ship->getCapacitorEnergy();
		float cost = ship->getCapacitorMaxEnergy() * 0.5f;
		if (cost <= 0 || cap < cost || !ship->isComponentFunctional(Components::CAPACITOR) ||
				!target->isComponentFunctional(Components::SHIELD0))
			return false;
		float front = Math::max(0.f, target->getMaxFrontShield() - target->getFrontShield());
		float rear = Math::max(0.f, target->getMaxRearShield() - target->getRearShield());
		if (front + rear <= 0)
			return false;
		float fraction = level == 3 ? 0.9f : level == 2 ? 0.5f : 0.f;
		float f = Math::min(ship->getFrontShield(), fraction * ship->getMaxFrontShield());
		float r = Math::min(ship->getRearShield(), fraction * ship->getMaxRearShield());
		float extra = Math::min(f + r, Math::max(0.f, front + rear - cost));
		float share = Math::min(1.f, (cost + extra) / (front + rear));
		ship->setCapacitorEnergy(cap - cost);
		if (extra > 0) {
			ship->setFrontShield(ship->getFrontShield() - extra * (f / (f + r)));
			ship->setRearShield(ship->getRearShield() - extra * (r / (f + r)));
		}
		target->setFrontShield(target->getFrontShield() + share * front);
		target->setRearShield(target->getRearShield() + share * rear);
		return true;
	}

	class Expire : public Task {
		ManagedWeakReference<ShipObject*> ref;
		const char* key;
	public:
		Expire(ShipObject* ship, const char* name) : key(name) { ref = ship; }
		void run() override {
			ManagedReference<ShipObject*> ship = ref.get();
			if (!ship)
				return;
			Locker locker(ship);
			if (ship->getPendingTask(key) != this)
				return;
			ship->removePendingTask(key);
			ship->updateActualEngineValues();
			auto pilot = ship->getPilot();
			if (pilot)
				pilot->sendSystemMessage(String("Pilot effect ended: ") + key);
		}
	};

	inline void timed(ShipObject* ship, const char* key) {
		Reference<Task*> task = new Expire(ship, key);
		ship->addPendingTask(key, task, PilotEffects::Duration);
		ship->updateActualEngineValues();
	}
}
