/*
		Solo: account companions. How a companion behaves, set from its device's Behavior window and
		saved on its character (PlayerObject screenplay data "account_companion", keys set_*).
*/

#ifndef COMPANIONSETTINGS_H_
#define COMPANIONSETTINGS_H_

#include "engine/engine.h"

class CompanionSettings {
public:
	enum Role { AUTO, TANK, RANGED, MELEE, SUPPORT, CONTROL, ROLE_COUNT };
	enum Priority { BALANCED, DAMAGE_FIRST, CONTROL_FIRST, THREAT_FIRST, PRIORITY_COUNT };
	enum Personality { STANDARD, CAUTIOUS, AGGRESSIVE_STYLE, PROTECTIVE, INDEPENDENT, PERSONALITY_COUNT };

	static String personalityName(int value) {
		static const char* const names[] = { "Standard", "Cautious", "Aggressive", "Protective", "Independent" };
		return names[value >= 0 && value < PERSONALITY_COUNT ? value : STANDARD];
	}

	static String roleName(int value) {
		static const char* const names[] = { "Auto", "Tank", "Ranged", "Melee", "Support", "Control" };
		return names[value >= 0 && value < ROLE_COUNT ? value : AUTO];
	}

	static String priorityName(int value) {
		static const char* const names[] = { "Balanced", "Damage first", "Control first", "Threat first" };
		return names[value >= 0 && value < PRIORITY_COUNT ? value : BALANCED];
	}

	int role = AUTO;
	int priority = BALANCED;
	int personality = STANDARD;
	int reserve = 0;
	int restock = 0;
	uint64 guardID = 0; // Active body IDs, valid for this outing only.
	uint64 patientID = 0;
	bool crowdControl = true;
	bool wounds = false;
	int buffMask = 0; // One bit per selected physical CreatureAttribute, personal to the Doctor.

	enum Fight {
		AGGRESSIVE, // joins any fight of yours or the group's
		DEFENSIVE,  // fights only what is attacking you, the group or itself
		PASSIVE,    // fights only when you command it to
		FIGHT_COUNT
	};

	int fight = AGGRESSIVE;
	bool tank = true;      // taunt, intimidate, warcry; goes for enemies on others first
	bool specials = true;  // uses its specials (costs action and mind)
	bool heal = true;      // heals, cures and revives
	bool rest = true;      // sits down to recover between fights
	int leash = 64;        // metres from you it will go to fight
	bool loot = false;     // loots your and your group's kills into your inventory
	bool gather = true;    // harvests corpses and samples beside you (with the skills for it)

	static const int LEASH_COUNT = 3;

	static int getLeashOption(int index) {
		static const int options[] = { 32, 48, 64 };
		return options[index % LEASH_COUNT];
	}

	static String getFightName(int fight) {
		switch (fight) {
		case DEFENSIVE: return "Defensive";
		case PASSIVE: return "Passive";
		default: return "Aggressive";
		}
	}

	static String getFightKey(int fight) {
		switch (fight) {
		case DEFENSIVE: return "defensive";
		case PASSIVE: return "passive";
		default: return "aggressive";
		}
	}

	static int parseFight(const String& key) {
		if (key == "defensive")
			return DEFENSIVE;

		if (key == "passive")
			return PASSIVE;

		return AGGRESSIVE;
	}

	// engine3 containers want these; never saved this way
	bool toBinaryStream(ObjectOutputStream* stream) {
		return false;
	}

	bool parseFromBinaryStream(ObjectInputStream* stream) {
		return false;
	}
};

#endif /* COMPANIONSETTINGS_H_ */
