/*
		Solo: account companions.

		The ability sorter. Reads every ability a character has learned and sorts it by
		what it is for in a fight: attacks, area attacks, control, threat, heals, cures,
		revives and buffs. Combat specials sort themselves from the command data, so any
		mix of professions works; abilities the command data can't describe (heals, buffs,
		stances) come from bin/scripts/managers/account_companion_abilities.lua.

		The companion's brain asks this for "what can I do" instead of knowing professions.
*/

#ifndef COMPANIONABILITIES_H_
#define COMPANIONABILITIES_H_

#include "engine/engine.h"
#include "engine/lua/Lua.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/creature/commands/CombatQueueCommand.h"
#include "server/zone/objects/creature/commands/effect/CommandEffect.h"
#include "server/zone/managers/objectcontroller/ObjectController.h"

class CompanionAbilities {
public:
	enum Role {
		ATTACK,      // single-target damage special
		AREA_ATTACK, // damage special that hits an area or a cone
		CONTROL,     // weakens or holds enemies without damage
		THREAT,      // pulls enemies onto the companion
		HEAL,        // health/action damage
		HEAL_WOUND,  // wounds
		HEAL_MIND,   // mind / battle fatigue
		CURE,        // states, poison, disease, fire, bleeding
		REVIVE,      // a fallen player
		BUFF_SELF,   // stances and self buffs
		BUFF_GROUP,  // whole-group helps
		BUFF_OTHER,  // a buff cast on another player
		ROLE_COUNT
	};

	struct SortedAbility {
		String name;
		int role;
		bool force;     // a Jedi power: listed, not used (stand-ins have no Force pool)
		String effects; // for attacks: what else it does, e.g. "stun, bleed"

		// engine3 containers want these; never saved
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

private:
	Vector<SortedAbility> abilities;

public:
	// engine3 containers want these; never saved
	bool toBinaryStream(ObjectOutputStream* stream) {
		return false;
	}

	bool parseFromBinaryStream(ObjectInputStream* stream) {
		return false;
	}

private:

	struct TableEntry {
		int role;
		bool force;

		// engine3 containers want these; never saved
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

	// Command name (lower case) -> role from the Lua table; role -1 = never used in a fight
	static VectorMap<String, TableEntry>& getTable() {
		static VectorMap<String, TableEntry> table = loadTable();
		return table;
	}

	static int parseRole(const String& role) {
		static const char* names[] = { "attack", "area_attack", "control", "threat", "heal", "heal_wound", "heal_mind", "cure", "revive", "buff_self", "buff_group", "buff_other" };

		for (int i = 0; i < ROLE_COUNT; ++i) {
			if (role == names[i])
				return i;
		}

		return -1; // "ignore" or anything unknown
	}

	static VectorMap<String, TableEntry> loadTable() {
		VectorMap<String, TableEntry> table;
		table.setNoDuplicateInsertPlan();

		Lua* lua = new Lua();
		lua->init();

		if (lua->runFile("scripts/managers/account_companion_abilities.lua")) {
			LuaObject roles = lua->getGlobalObject("companionAbilityRoles");

			if (roles.isValidTable()) {
				for (int i = 1; i <= roles.getTableSize(); ++i) {
					LuaObject row = roles.getObjectAt(i);

					if (row.isValidTable()) {
						TableEntry entry;
						entry.role = parseRole(row.getStringAt(2));
						entry.force = row.getBooleanField("force");

						table.put(row.getStringAt(1).toLowerCase(), entry);
					}

					row.pop();
				}
			}

			roles.pop();
		} else {
			Logger::console.error("[CompanionAbilities] could not load scripts/managers/account_companion_abilities.lua");
		}

		delete lua;

		return table;
	}

	static String describeEffects(const CombatQueueCommand* command) {
		Vector<String> parts;

		const VectorMap<uint8, StateEffect>* states = command->getStateEffects();

		for (int i = 0; states != nullptr && i < states->size(); ++i) {
			switch (states->elementAt(i).getKey()) {
			case CommandEffect::STUN: parts.add("stun"); break;
			case CommandEffect::KNOCKDOWN: parts.add("knockdown"); break;
			case CommandEffect::POSTUREDOWN: parts.add("posture down"); break;
			case CommandEffect::DIZZY: parts.add("dizzy"); break;
			case CommandEffect::BLIND: parts.add("blind"); break;
			case CommandEffect::INTIMIDATE: parts.add("intimidate"); break;
			case CommandEffect::NEXTATTACKDELAY: parts.add("delay"); break;
			default: break;
			}
		}

		if (command->getDotEffects() != nullptr && command->getDotEffects()->size() > 0)
			parts.add("damage over time");

		StringBuffer out;

		for (int i = 0; i < parts.size(); ++i)
			out << (i > 0 ? ", " : "") << parts.get(i);

		return out.toString();
	}

public:
	/**
	 * Sort everything the character has learned. Pre: character locked (reads its ability list).
	 */
	static CompanionAbilities sort(CreatureObject* character, ObjectController* objectController) {
		CompanionAbilities result;

		if (character == nullptr || objectController == nullptr)
			return result;

		auto ghost = character->getPlayerObject();

		if (ghost == nullptr)
			return result;

		const AbilityList* list = ghost->getAbilityList();
		VectorMap<String, TableEntry>& table = getTable();
		VectorMap<String, bool> seen;
		seen.setNoDuplicateInsertPlan();

		for (int i = 0; list != nullptr && i < list->size(); ++i) {
			const Ability* learned = list->get(i);

			if (learned == nullptr)
				continue;

			String name = learned->getAbilityName();
			String key = name.toLowerCase();

			if (key == "attack" || seen.contains(key))
				continue;

			seen.put(key, true);

			// Commands are keyed by their lower-case name; skills list them in camel case (healDamage).
			const QueueCommand* queueCommand = objectController->getQueueCommand(key);

			if (queueCommand == nullptr)
				continue; // a certification or a skill flag, not something you can do

			SortedAbility ability;
			ability.name = name;
			ability.force = queueCommand->isJediCommand();
			ability.role = -1;

			// The table wins: it names what the command data can't say.
			int found = table.find(key);

			if (found >= 0) {
				const TableEntry& entry = table.elementAt(found).getValue();

				ability.role = entry.role;
				ability.force = ability.force || entry.force;
			} else {
				const CombatQueueCommand* combat = dynamic_cast<const CombatQueueCommand*>(queueCommand);

				if (combat == nullptr)
					continue; // not a fighting ability and not in the table

				ability.force = ability.force || combat->getForceCost() > 0 || combat->isForceAttack();
				ability.effects = describeEffects(combat);

				if (combat->getPoolsToDamage() != 0)
					ability.role = (combat->isAreaAction() || combat->isConeAction()) ? AREA_ATTACK : ATTACK;
				else if (!ability.effects.isEmpty())
					ability.role = CONTROL;
			}

			if (ability.role < 0)
				continue;

			result.abilities.add(ability);
		}

		return result;
	}

	const Vector<SortedAbility>& getAll() const {
		return abilities;
	}

	// Command names (lower case) of a role the companion can use (no Force powers).
	Vector<String> get(int role) const {
		Vector<String> out;

		for (int i = 0; i < abilities.size(); ++i) {
			const SortedAbility& ability = abilities.get(i);

			if (ability.role == role && !ability.force)
				out.add(ability.name.toLowerCase());
		}

		return out;
	}

	bool has(int role) const {
		for (int i = 0; i < abilities.size(); ++i) {
			if (abilities.get(i).role == role && !abilities.get(i).force)
				return true;
		}

		return false;
	}

	// True if the character knows this command (any case) and can use it (no Force powers).
	bool knows(const String& command) const {
		String key = command.toLowerCase();

		for (int i = 0; i < abilities.size(); ++i) {
			const SortedAbility& ability = abilities.get(i);

			if (!ability.force && ability.name.toLowerCase() == key)
				return true;
		}

		return false;
	}

	// Every damaging special, single and area, for the stand-in's attack maps.
	Vector<String> getAttacks() const {
		Vector<String> out = get(ATTACK);
		Vector<String> area = get(AREA_ATTACK);

		for (int i = 0; i < area.size(); ++i)
			out.add(area.get(i));

		return out;
	}

	static String getRoleTitle(int role) {
		switch (role) {
		case ATTACK: return "Attacks";
		case AREA_ATTACK: return "Area attacks";
		case CONTROL: return "Control";
		case THREAT: return "Threat";
		case HEAL: return "Heals";
		case HEAL_WOUND: return "Wound heals";
		case HEAL_MIND: return "Mind heals";
		case CURE: return "Cures";
		case REVIVE: return "Revives";
		case BUFF_SELF: return "Stances and self buffs";
		case BUFF_GROUP: return "Group buffs";
		case BUFF_OTHER: return "Buffs on others";
		default: return "Other";
		}
	}

	// What the companion does with a role today.
	static bool isUsedInFights(int role) {
		return role == ATTACK || role == AREA_ATTACK || role == HEAL || role == CONTROL || role == THREAT || role == CURE || role == REVIVE;
	}
};

#endif /* COMPANIONABILITIES_H_ */
