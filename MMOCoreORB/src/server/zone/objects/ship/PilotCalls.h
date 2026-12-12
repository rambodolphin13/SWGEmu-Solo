#pragma once
#include "server/zone/objects/ship/PilotSupport.h"

namespace PilotSpecial {
	// A call belongs to one flight. Also retire bombers when their assigned target leaves.
	class Departure : public Task {
		ManagedWeakReference<ShipAiAgent*> agentRef;
		ManagedWeakReference<ShipObject*> sourceRef, targetRef;
		uint64 pilotID;
		bool strike;
		int seconds;
	public:
		Departure(ShipAiAgent* agent, ShipObject* source, ShipObject* target, int duration)
			: pilotID(source->getPilot()->getObjectID()), strike(target != nullptr), seconds(duration) {
			agentRef = agent;
			sourceRef = source;
			targetRef = target;
		}

		void run() override {
			ManagedReference<ShipAiAgent*> agent = agentRef.get();
			if (!agent)
				return;
			ManagedReference<ShipObject*> source = sourceRef.get(), target = targetRef.get();
			Locker lock(agent);
			if (agent->getPendingTask(PilotEffects::Support) != this)
				return;
			auto pilot = source ? source->getPilot() : nullptr;
			if (--seconds > 0 && pilot && pilot->getObjectID() == pilotID && agent->getZone() &&
					agent->getZone() == source->getZone() && !source->isDestroying() &&
					(!strike || (target && !target->isDestroying() && target->getZone() == agent->getZone()))) {
				reschedule(1000);
				return;
			}
			agent->removePendingTask(PilotEffects::Support);
			if (agent->getZone() && !agent->isDestroying())
				agent->destroyObjectFromWorld(true);
		}
	};

	inline ManagedReference<ShipAiAgent*> summon(ShipObject* source, const String& name, int offset,
												  ShipObject* victim = nullptr, bool service = false) {
		ManagedReference<ShipAiAgent*> agent = ShipManager::instance()->createAiShip(name);
		if (!agent)
			return nullptr;
		Locker lock(agent);
		auto zone = source->getZone();
		auto pos = victim ? victim->getWorldPosition() : source->getWorldPosition();
		pos.setX(Math::clamp(-7999.f, pos.getX() + (service ? 75.f : 200.f), 7999.f));
		pos.setY(Math::clamp(-7999.f, pos.getY() + offset * 80.f, 7999.f));
		agent->initializePosition(pos.getX(), pos.getZ(), pos.getY());
		agent->initializeTransform(pos, Quaternion::IDENTITY);
		agent->setHomeLocation(pos.getX(), pos.getZ(), pos.getY(), Quaternion::IDENTITY);
		agent->setDespawnOnNoPlayerInRange(false);
		if (service) {
			agent->setCustomObjectName("Mobile Starship Service", false);
			agent->setOptionBit(OptionBitmask::INVULNERABLE, false);
		}
		agent->setHyperspacing(true);
		if (!zone || !zone->transferObject(agent, -1, true)) {
			agent->destroyObjectFromWorld(true);
			return nullptr;
		}
		agent->setHyperspacing(false);
		Reference<Task*> task = new Departure(agent, source, victim, service ? 30 : 60);
		agent->addPendingTask(PilotEffects::Support, task, 1000);
		if (service) {
			agent->setFollowShipObject(source);
		} else if (victim) {
			if (!victim->isAttackableBy(agent)) {
				agent->destroyObjectFromWorld(true);
				return nullptr;
			}
			agent->addEnemyShip(victim->getObjectID());
			auto threats = agent->getThreatMap();
			if (threats) {
				threats->addAggro(victim, 50, 60000);
				threats->setThreatState(victim, ThreatStates::TAUNTED, 60000, 60000);
			}
			agent->setDefender(victim);
		}
		return agent;
	}

	inline int callGroup(ShipObject* ship, ShipObject* target, int level) {
		int count = 0;
		int size = target ? level * 2 : level + 2;
		String type = target ? String("player_command_tie_bomber_tier") + String::valueOf(level + 1)
							 : String("blacksun_fighter_s01_tier") + String::valueOf(level * 2);
		for (int i = 0; i < size; ++i) {
			auto agent = summon(ship, type, 2 * i - size + 1, target);
			if (agent)
				++count;
		}
		return count;
	}

	// Area effects respect the same attackability checks as a projectile. The
	// discharge damages systems but leaves the final kill to ordinary combat.
	inline int pulse(ShipObject* ship, int level, bool nebula) {
		float range = nebula ? 600.f : 200.f + 100.f * level;
		float cost = ship->getCapacitorMaxEnergy() * 0.25f * level;
		if (!nebula && (cost <= 0 || ship->getCapacitorEnergy() < cost ||
				!ship->isComponentFunctional(Components::CAPACITOR)))
			return -1;
		float strength = nebula ? 0.6f : 0.16f * level;
		Vector<ManagedReference<ShipObject*>> ships;
		shipsAround(ship, range, ships);
		int hits = 0;
		for (int i = 0; i < ships.size(); ++i) {
			ShipObject* other = ships.get(i);
			Locker lock(other, ship);
			if (!nearby(ship, other, range) || !other->isAttackableBy(ship) ||
					other->isDisabledInvulnerable() || other->isInNoCombatArea())
				continue;
			auto delta = other->getDeltaVector();
			float shieldFactor = PilotEffects::factor(other, PilotEffects::SystemType::Shield);
			float front = Math::min(other->getFrontShield(), 1000.f * strength / shieldFactor);
			float rear = Math::min(other->getRearShield(), 1000.f * strength / shieldFactor);
			other->setFrontShield(other->getFrontShield() - front, false, nullptr, delta);
			other->setRearShield(other->getRearShield() - rear, false, nullptr, delta);
			if (front + rear <= 0.f && other->getChassisCurrentHealth() > 1.f)
				other->setCurrentChassisHealth(Math::max(1.f, other->getChassisCurrentHealth() - 300.f * strength),
											   false, nullptr, delta);
			if (level > 1 || nebula) {
				for (int slot = 0; slot < Components::SIZE; ++slot) {
					if (!other->isComponentInstalled(slot) || !other->isComponentFunctional(slot))
						continue;
					float hp = other->getCurrentHitpointsMap()->get(slot);
					if (hp > 1.f)
						other->setComponentHitpoints(slot, Math::max(1.f, hp * (1.f - strength * 0.5f)),
													 nullptr, DeltaMapCommands::SET, delta);
					if (level == 2 && !nebula)
						break;
				}
			}
			other->updateLastDamageReceived();
			if (delta)
				delta->sendMessages(other);
			if (other->isShipAiAgent()) {
				auto agent = other->asShipAiAgent();
				agent->setDefender(ship);
			}
			++hits;
		}
		if (hits && !nebula) {
			ship->setCapacitorEnergy(Math::max(0.f, ship->getCapacitorEnergy() - cost));
			if (level == 3) {
				ship->setFrontShield(ship->getFrontShield() * 0.5f);
				ship->setRearShield(ship->getRearShield() * 0.5f);
			}
		}
		return hits;
	}
}
