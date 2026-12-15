/*
 * Solo: account companions.
 *
 * Behavior tree leaves for the stand-in NPC that plays another character on your account
 * (see AccountCompanionManager and bin/scripts/ai/companion.lua). The companion acts like a
 * player in your group: it joins the group's fights on its own instead of waiting for a command.
 */

#ifndef COMPANIONACTIONS_H_
#define COMPANIONACTIONS_H_

#include "server/zone/objects/creature/ai/AiAgent.h"
#include "server/zone/objects/creature/ai/bt/Behavior.h"
#include "server/zone/objects/group/GroupObject.h"
#include "server/zone/objects/intangible/PetControlDevice.h"
#include "server/zone/managers/creature/PetManager.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"
#include "server/zone/managers/companion/CompanionCombat.h"
#include "server/zone/managers/objectcontroller/ObjectController.h"
#include "server/zone/objects/creature/commands/CombatQueueCommand.h"
#include "server/zone/objects/tangible/threat/ThreatMap.h"
#include "server/zone/objects/tangible/weapon/WeaponObject.h"
#include "templates/params/creature/CreatureAttribute.h"

namespace server {
namespace zone {
namespace objects {
namespace creature {
namespace ai {
namespace bt {
namespace leaf {

// The one an enemy is fighting: an NPC's current target, or a player's main defender.
static inline ManagedReference<SceneObject*> companionVictim(CreatureObject* enemy) {
	if (enemy->isAiAgent())
		return enemy->asAiAgent()->getFollowObject().get();
	return enemy->getMainDefender();
}

static inline bool otherCompanionTank(CreatureObject* victim) {
	if (!victim->isPet())
		return false;
	auto device = victim->getControlDevice().get().castTo<PetControlDevice*>();
	auto manager = AccountCompanionManager::instance();
	return device != nullptr && device->isAccountCompanion() &&
		CompanionCombat::effectiveRole(manager->getSettings(victim->getObjectID()),
			manager->getKit(victim->getObjectID()), false) == CompanionSettings::TANK;
}

/*
 * Picks the companion's target, like a player in the group would:
 *   1. the target of an attack command, while it lasts
 *   2. for a tank, an enemy attacking its assigned guard target
 *   3. control adds and party protection, then the personality's preferred assist
 *   4. whatever the owner is fighting (protect)
 *   5. whatever a group member near the owner is fighting, the weakest first (defend the group)
 *   6. whatever is attacking the companion itself
 * Nothing farther than "leash" metres (default 64) from the owner is chosen. Peaceful creatures are
 * never picked: only things already in combat with the group, or an explicit command target.
 * Writes "targetProspect" like the other GetProspect leaves.
 */
class GetProspectFromCompanion : public Behavior {
	float leash;

public:
	GetProspectFromCompanion(const String& className, const uint32 id, const LuaObject& args) : Behavior(className, id, args), leash(64.f) {
		parseArgs(args);
	}

	GetProspectFromCompanion(const GetProspectFromCompanion& a) : Behavior(a), leash(a.leash) {
	}

	GetProspectFromCompanion& operator=(const GetProspectFromCompanion& a) {
		if (this == &a)
			return *this;

		Behavior::operator=(a);
		leash = a.leash;
		return *this;
	}

	void parseArgs(const LuaObject& args) {
		leash = getArg<float>()(args, "leash");

		if (leash <= 0.f)
			leash = 64.f;
	}

	String print() const {
		StringBuffer msg;
		msg << className << "-" << leash;
		return msg.toString();
	}

	Behavior::Status execute(AiAgent* agent, unsigned int startIdx = 0) const {
		if (agent == nullptr || !agent->isPet())
			return FAILURE;

		agent->eraseBlackboard("targetProspect");
		agent->eraseBlackboard("companionRangeLeash");
		agent->eraseBlackboard("companionControlAdd");
		agent->eraseBlackboard("companionFocus");
		agent->eraseBlackboard("companionAvoidArea");

		ManagedReference<CreatureObject*> owner = agent->getLinkedCreature().get();

		if (owner == nullptr || owner->getZone() == nullptr)
			return FAILURE;

		// The Behavior window: how far it goes, and which fights it joins
		CompanionSettings settings = AccountCompanionManager::instance()->getSettings(agent->getObjectID());
		float reach = Math::min(leash, (float) settings.leash);
		bool defensive = settings.fight == CompanionSettings::DEFENSIVE;
		auto kit = AccountCompanionManager::instance()->getKit(agent->getObjectID());
		const int role = CompanionCombat::effectiveRole(settings, kit, agent->hasRangedWeapon());
		const bool tank = role == CompanionSettings::TANK;
		const bool protective = settings.personality == CompanionSettings::PROTECTIVE;
		const bool independent = CompanionCombat::preferWeakest(settings);
		const bool control = CompanionCombat::controlAdds(settings, role, kit.has(CompanionAbilities::CONTROL) &&
			agent->checkCooldownRecovery("companion_control") && agent->getCommandQueueSize() == 0);
		const bool checkIncoming = tank || control || protective;
		const bool scanParty = checkIncoming || independent || kit.has(CompanionAbilities::AREA_ATTACK);

		auto canFight = [&](SceneObject* object) {
			if (!isEnemy(agent, owner, object, reach))
				return false;
			auto enemy = object->asCreatureObject();
			if (enemy->hasAttackDelay()) {
				agent->writeBlackboard("companionAvoidArea", true);
				return false;
			}
			return (!defensive || isAttackingUs(agent, owner, enemy)) &&
				(role != CompanionSettings::SUPPORT || enemy->isInRange(owner, 12.f));
		};

		// 1. an attack command
		Reference<PetControlDevice*> device = agent->getControlDevice().castTo<PetControlDevice*>();

		if (device != nullptr) {
			uint32 command = device->getLastCommand();

			// Stand down before considering assist, threat or group targets.
			// The target tree runs ExitCombat when no prospect is selected.
			if (command == PetManager::STAY || (command == PetManager::FOLLOW && agent->peekBlackboard("companionRetreat")))
				return FAILURE;

			if (!tank && agent->hasRangedWeapon())
				agent->writeBlackboard("companionRangeLeash", reach);

			if (command == PetManager::ATTACK || command == PetManager::SPECIAL_ATTACK1 || command == PetManager::SPECIAL_ATTACK2) {
				ManagedReference<SceneObject*> commanded = device->getLastCommandTarget().get();

				if (isEnemy(agent, owner, commanded, reach)) {
					agent->writeBlackboard("companionFocus", commanded->getObjectID());
					return choose(agent, commanded);
				}
			}
		}

		// Passive: only what you command it to fight
		if (settings.fight == CompanionSettings::PASSIVE)
			return FAILURE;

		// A damaging hit breaks Warcry. Do not keep queued swings against a
		// newly delayed target. Direct focus above is the owner's override.
		auto previous = agent->getFollowObject().get();
		if (previous != nullptr && previous != owner && previous->isCreatureObject() &&
				previous->asCreatureObject()->hasAttackDelay())
			agent->clearQueueActions(true);

		Vector<ManagedReference<SceneObject*> > candidates;
		Vector<ManagedReference<TangibleObject*> > incoming;

		{
			Locker olock(owner, agent);

			// Assist the owner's current target before other outgoing attacks.
			if (owner->isInCombat()) {
				ManagedReference<SceneObject*> ownerTarget = owner->getZoneServer()->getObject(owner->getTargetID());

				if (ownerTarget != nullptr && owner->hasDefender(ownerTarget))
					candidates.add(ownerTarget);
			}

			addDefenders(owner, candidates);
			if (checkIncoming)
				owner->getThreatMap()->copyActiveThreatsTo(incoming);
		}

		// Preserve ordinary assist order as the fallback. Tanks check the whole group
		// before committing to it, even if the owner already has a target.
		ManagedReference<SceneObject*> assist;
		for (int i = 0; i < candidates.size(); ++i) {
			if (canFight(candidates.get(i))) {
				assist = candidates.get(i);
				if (!scanParty)
					return choose(agent, assist);
				break;
			}
		}

		// The group: collect outgoing targets and current incoming threats.
		if (!scanParty)
			candidates.removeAll();

		ManagedReference<GroupObject*> group = owner->getGroup();

		if (group != nullptr) {
			Vector<ManagedReference<CreatureObject*> > members;

			{
				Locker glock(group, agent);

				for (int i = 0; i < group->getGroupSize(); ++i) {
					Reference<CreatureObject*> member = group->getGroupMember(i);

					if (member != nullptr && member != owner && member != agent)
						members.add(member);
				}
			}

			for (int i = 0; i < members.size(); ++i) {
				CreatureObject* member = members.get(i);

				if (member->getZone() != owner->getZone() || !member->isInRange(owner, reach))
					continue;

				Locker mlock(member, agent);

				if (member->isInCombat())
					addDefenders(member, candidates);
				if (checkIncoming)
					member->getThreatMap()->copyActiveThreatsTo(incoming);
			}
		}

		// A member can have no defenders after Hold while still taking hits.
		// Incoming entries must pass the current-victim checks below and must
		// never become ordinary assist targets on the strength of old aggro.
		const int outgoingCount = candidates.size();
		for (int i = 0; i < incoming.size(); ++i) {
			TangibleObject* attacker = incoming.get(i);
			if (attacker != nullptr && attacker->isAiAgent() && attacker->asAiAgent()->isInCombat())
				candidates.add(attacker);
		}

		ManagedReference<SceneObject*> weakest;
		ManagedReference<SceneObject*> threat;
		ManagedReference<SceneObject*> add;
		bool guarding = false;
		float priority = 2.f;
		float weakestShare = 3.f;

		for (int i = 0; i < candidates.size(); ++i) {
			SceneObject* candidate = candidates.get(i);

			if (!canFight(candidate))
				continue;

			CreatureObject* creo = candidate->asCreatureObject();
			if (control && assist != nullptr && candidate != assist && add == nullptr &&
					creo->isAiAgent() && creo->isInCombat() && isAttackingUs(agent, owner, creo) &&
					!creo->isIntimidated() && !creo->isKnockedDown() && !creo->isStunned() &&
					creo->isInRange(agent, 24.f) && agent->checkLineOfSight(creo))
				add = candidate;
			float share = creo->getMaxHAM(CreatureAttribute::HEALTH) > 0 ? (float) creo->getHAM(CreatureAttribute::HEALTH) / creo->getMaxHAM(CreatureAttribute::HEALTH) : 1.f;
			if (i < outgoingCount && share < weakestShare) {
				weakestShare = share;
				weakest = candidate;
			}

			if ((!tank && !protective) || !creo->isAiAgent() || !creo->isInCombat())
				continue;
			auto victim = companionVictim(creo);
			if (victim == nullptr || victim == agent || !victim->isCreatureObject())
				continue;
			auto ally = victim->asCreatureObject();
			if ((ally != owner && (group == nullptr || ally->getGroup() != group)) ||
					ally->getZone() != owner->getZone() || !ally->isInRange(owner, reach) ||
					ally->isDead() || ally->isIncapacitated())
				continue;

			// Only match the assigned ID against a live and nearby party victim.
			// Stored or departed companions fall back to party protection.
			const bool guarded = tank && settings.guardID != 0 && ally->getObjectID() == settings.guardID;
			if (!guarded && !protective && !creo->asAiAgent()->isTauntable())
				continue;
			const float score = CompanionCombat::protectionPriority(ally->getHAM(CreatureAttribute::HEALTH),
				ally->getMaxHAM(CreatureAttribute::HEALTH), ally == owner, otherCompanionTank(ally), guarded, protective);
			if (score < priority) {
				priority = score;
				threat = candidate;
				guarding = guarded;
			}
		}

		if (guarding)
			return choose(agent, threat);
		if (add != nullptr) {
			agent->writeBlackboard("companionControlAdd", add->getObjectID());
			return choose(agent, add);
		}
		if (threat != nullptr)
			return choose(agent, threat);
		if (independent && weakest != nullptr)
			return choose(agent, weakest);
		if (assist != nullptr)
			return choose(agent, assist);
		if (weakest != nullptr)
			return choose(agent, weakest);

		// Finally, whatever is attacking the companion.
		ManagedReference<SceneObject*> own = agent->getThreatMap()->getHighestThreatAttacker();

		if (own == nullptr)
			own = agent->getMainDefender();

		if (canFight(own))
			return choose(agent, own);

		return FAILURE;
	}

private:
	static void addDefenders(CreatureObject* creature, Vector<ManagedReference<SceneObject*> >& out) {
		const DeltaVector<ManagedReference<SceneObject*> >* defenders = creature->getDefenderList();

		for (int i = 0; i < defenders->size(); ++i) {
			SceneObject* defender = defenders->get(i);

			if (defender != nullptr)
				out.add(defender);
		}
	}

	static bool isEnemy(AiAgent* agent, CreatureObject* owner, SceneObject* object, float reach) {
		if (object == nullptr || !object->isCreatureObject() || object == agent || object == owner)
			return false;

		CreatureObject* creo = object->asCreatureObject();

		if (creo->isDead() || creo->getZone() == nullptr || creo->getZone() != owner->getZone())
			return false;

		if (!creo->isInRange(owner, reach))
			return false;

		// never a group member, never another of the owner's pets
		if (owner->getGroup() != nullptr && creo->getGroup() == owner->getGroup())
			return false;

		if (creo->isPet() && creo->getLinkedCreature().get() == owner)
			return false;

		return creo->isAttackableBy(agent);
	}

	// Defensive: the enemy is fighting the owner, the companion or someone in the owner's group.
	static bool isAttackingUs(AiAgent* agent, CreatureObject* owner, CreatureObject* enemy) {
		if (enemy == nullptr)
			return false;

		auto victim = companionVictim(enemy);

		if (victim == nullptr)
			return false;

		if (victim == owner || victim == agent)
			return true;

		ManagedReference<GroupObject*> group = owner->getGroup();

		return group != nullptr && victim->isCreatureObject() && victim->asCreatureObject()->getGroup() == group;
	}

	static Behavior::Status choose(AiAgent* agent, SceneObject* target) {
		// The blackboard is typed: readers (CheckTargetIsValid, SetDefenderFromProspect) ask for a
		// ManagedReference, so a raw pointer here would never be read back.
		ManagedReference<SceneObject*> prospect = target;

		Locker clocker(prospect, agent);

		agent->writeBlackboard("targetProspect", prospect);

		return SUCCESS;
	}
};

/*
 * The companion's next move, like a player with its character's abilities would choose it:
 *   1. a tank (knows taunt) taunts an enemy that is fighting someone else
 *   2. control (intimidate, warcry) now and then
 *   3. a special at the personality's frequency, if it can still keep a reserve
 *   4. otherwise a plain attack while action and mind recover
 * Specials cost what they cost a player (CombatManager::applySpecialAttackCost).
 */
class SelectCompanionAttack : public Behavior {
	static const int TAUNT_COOLDOWN_MS = 8000;
	static const int CONTROL_COOLDOWN_MS = 15000;

public:
	SelectCompanionAttack(const String& className, const uint32 id, const LuaObject& args) : Behavior(className, id, args) {
	}

	SelectCompanionAttack(const SelectCompanionAttack& a) : Behavior(a) {
	}

	Behavior::Status execute(AiAgent* agent, unsigned int startIdx = 0) const {
		if (agent == nullptr || agent->isDead())
			return FAILURE;

		ManagedReference<SceneObject*> follow = agent->getFollowObject().get();
		ZoneServer* zoneServer = agent->getZoneServer();

		if (follow == nullptr || !follow->isCreatureObject() || zoneServer == nullptr)
			return agent->selectDefaultAttack() ? SUCCESS : FAILURE;

		ObjectController* objectController = zoneServer->getObjectController();
		CreatureObject* target = follow->asCreatureObject();
		CompanionAbilities kit = AccountCompanionManager::instance()->getKit(agent->getObjectID());
		CompanionSettings settings = AccountCompanionManager::instance()->getSettings(agent->getObjectID());

		const int role = CompanionCombat::effectiveRole(settings, kit, agent->hasRangedWeapon());
		const bool tank = role == CompanionSettings::TANK;
		const int reserve = CompanionCombat::reservePercent(settings);
		const bool focused = agent->peekBlackboard("companionFocus") &&
			agent->readBlackboard("companionFocus").get<uint64>() == target->getObjectID();
		if (!focused && target->hasAttackDelay())
			return FAILURE;

		auto useControl = [&]() {
			if (!settings.crowdControl || !kit.has(CompanionAbilities::CONTROL) ||
					!agent->checkCooldownRecovery("companion_control") || !agent->checkLineOfSight(target))
				return false;
			if (!pick(agent, objectController, kit.get(CompanionAbilities::CONTROL), target, reserve, true))
				return false;
			agent->updateCooldownTimer("companion_control", CONTROL_COOLDOWN_MS);
			return true;
		};

		// Never substitute damage if a secondary control target moved or
		// became invalid between selection and execution.
		if (agent->peekBlackboard("companionControlAdd")) {
			if (agent->readBlackboard("companionControlAdd").get<uint64>() == target->getObjectID() && useControl())
				return SUCCESS;
			agent->updateCooldownTimer("companion_control", 1000);
			return FAILURE;
		}
		const bool controlFirst = settings.priority == CompanionSettings::CONTROL_FIRST ||
			(role == CompanionSettings::CONTROL && settings.priority == CompanionSettings::BALANCED);
		if (controlFirst && useControl())
			return SUCCESS;

		auto useDamage = [&]() {
			const CreatureAttackMap* attackMap = agent->getAttackMap();
			if (!settings.specials || attackMap == nullptr || attackMap->size() == 0)
				return false;
			Vector<String> specials;
			for (int i = 0; i < attackMap->size(); ++i)
				specials.add(attackMap->getCommand(i));
			return pick(agent, objectController, specials, target, reserve);
		};
		const bool damageFirst = settings.priority == CompanionSettings::DAMAGE_FIRST;
		if (damageFirst && useDamage())
			return SUCCESS;

		if (tank && agent->checkCooldownRecovery("companion_taunt") &&
				target->isAiAgent() && target->asAiAgent()->isTauntable() && agent->checkLineOfSight(target)) {
			auto victim = companionVictim(target);
			if (victim != agent && !(victim != nullptr && victim->isCreatureObject() && otherCompanionTank(victim->asCreatureObject())) &&
					pick(agent, objectController, kit.get(CompanionAbilities::THREAT), target, reserve)) {
				agent->updateCooldownTimer("companion_taunt", TAUNT_COOLDOWN_MS);
				return SUCCESS;
			}
		}

		// Between taunts, threat-first tanks keep building hate with damage.
		const bool threatFirst = tank && settings.priority == CompanionSettings::THREAT_FIRST;
		if (threatFirst && useDamage())
			return SUCCESS;
		if (!controlFirst && (tank || role == CompanionSettings::CONTROL) && useControl())
			return SUCCESS;
		if (!damageFirst && !threatFirst && CompanionCombat::tryDamageSpecial(settings, System::random(1) == 0) && useDamage())
			return SUCCESS;

		// 4. a plain attack
		return agent->selectDefaultAttack() ? SUCCESS : FAILURE;
	}

private:
	// Chooses one of the commands, starting at a random one, that the companion can pay for.
	static bool pick(AiAgent* agent, ObjectController* objectController, const Vector<String>& commands, CreatureObject* target, int reserve, bool control = false) {
		if (objectController == nullptr || commands.size() == 0)
			return false;

		int start = System::random(commands.size() - 1);

		for (int i = 0; i < commands.size(); ++i) {
			const String& name = commands.get((start + i) % commands.size());
			const CombatQueueCommand* command = dynamic_cast<const CombatQueueCommand*>(objectController->getQueueCommand(name));

			if (command == nullptr || !canAfford(agent, command, reserve) ||
					(command->getRange() > 0 && !target->isInRange(agent, command->getRange())) ||
					(agent->peekBlackboard("companionAvoidArea") && (command->isAreaAction() || command->isConeAction())) ||
					(control && !agent->validateStateAttack(target, name.hashCode())))
				continue;

			agent->setNextAction(name, "");
			return true;
		}

		return false;
	}

	static bool canAfford(AiAgent* agent, const CombatQueueCommand* command, int reserve) {
		ManagedReference<WeaponObject*> weapon = agent->getWeapon();

		if (weapon == nullptr || !(command->getWeaponType() & weapon->getWeaponBitmask()))
			return false;

		float health = agent->calculateCostAdjustment(CreatureAttribute::STRENGTH, weapon->getHealthAttackCost() * command->getHealthCostMultiplier());
		float action = agent->calculateCostAdjustment(CreatureAttribute::QUICKNESS, weapon->getActionAttackCost() * command->getActionCostMultiplier());
		float mind = agent->calculateCostAdjustment(CreatureAttribute::FOCUS, weapon->getMindAttackCost() * command->getMindCostMultiplier());

		return keepsReserve(agent, CreatureAttribute::HEALTH, health, reserve) &&
			keepsReserve(agent, CreatureAttribute::ACTION, action, reserve) &&
			keepsReserve(agent, CreatureAttribute::MIND, mind, reserve);
	}

	static bool keepsReserve(AiAgent* agent, uint8 pool, float cost, int reserve) {
		if (cost <= 0)
			return true;

		return agent->getHAM(pool) - cost >= agent->getMaxHAM(pool) * reserve / 100;
	}
};

}
}
}
}
}
}
}


#endif /* COMPANIONACTIONS_H_ */
