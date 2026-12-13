/*
 * StatBreakdown.h
 *
 * Solo: the "/stat" window. Shows every stat of a character and where each part comes from: skills, species,
 * gear, buffs, buildings, cities, droids, ability bonuses (skill mods), and base, buffs, armour and wounds (HAM),
 * plus the resists and encumbrance of each worn armour piece.
 *
 * The model (ModStat, HamStat and the helpers below) is plain data so the unit test can check it without a
 * server; StatBreakdown.cpp fills it from a creature and sends the SUI windows.
 */

#ifndef STATBREAKDOWN_H_
#define STATBREAKDOWN_H_

#include "engine/engine.h"

namespace server {
namespace zone {
namespace objects {
namespace creature {
	class CreatureObject;
}
}
}
}

using namespace server::zone::objects::creature;

class StatBreakdown {
public:
	// The SUI window type of the /stat windows. Kept here rather than in SuiWindowType.h, which nearly every
	// command includes, so adding it doesn't rebuild them all; 1210 is taken (Solo types are 1200+).
	static const uint32 WINDOW_TYPE = 1210;

	// Source types, the same values as SkillModManager's (kept here so the model needs no server headers).
	static const uint32 TYPE_TEMPLATE = 0x101;
	static const uint32 TYPE_SKILLBOX = 0x103;
	static const uint32 TYPE_WEARABLE = 0x1001;
	static const uint32 TYPE_STRUCTURE = 0x1002;
	static const uint32 TYPE_CITY = 0x1003;
	static const uint32 TYPE_DROID = 0x1004;
	static const uint32 TYPE_BUFF = 0x10001;
	static const uint32 TYPE_ABILITYBONUS = 0x10002;

	static const int TYPECOUNT = 8;
	static const uint32 TYPES[TYPECOUNT];

	struct Part {
		uint32 type;
		String source;
		int value;

		Part() : type(0), value(0) {
		}

		Part(uint32 t, const String& s, int v) : type(t), source(s), value(v) {
		}

		// engine3's Vector wants these; the breakdown is never saved.
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

	// One skill mod: the raw sum of each source type, the same sum after that type's cap, and the named parts.
	class ModStat {
	public:
		String name;		// e.g. rifle_accuracy
		String displayName; // e.g. Rifle Accuracy
		VectorMap<uint32, int> raw;
		VectorMap<uint32, int> capped;
		Vector<Part> parts;

		ModStat() {
			raw.setNullValue(0);
			raw.setAllowOverwriteInsertPlan();
			capped.setNullValue(0);
			capped.setAllowOverwriteInsertPlan();
		}

		// The value the character has: the sum of every type after its cap (SkillModList::getSkillMod).
		int getTotal() const;

		// Sets one type's raw value and applies its cap (min and max 0 = no cap, as in SkillModList).
		void setType(uint32 type, int value, int minCap, int maxCap);

		void addPart(uint32 type, const String& source, int value);

		// For each type, adds a "not itemised" part for whatever the named parts don't explain, so the parts of a
		// type always add up to that type's raw value. Types that can't be itemised (species, city, ...) get one
		// part with the type's name.
		void addUnexplainedParts();

		bool isEmpty() const;

		// engine3's Vector wants these; the breakdown is never saved.
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

	// One HAM attribute (health, strength, ...). max = base + buffs - armour + other.
	class HamStat {
	public:
		uint8 attribute;
		String displayName;
		int base;
		int max;
		int current;
		int wounds;
		int buffs;
		int armour;
		Vector<Part> buffParts;

		HamStat() : attribute(0), base(0), max(0), current(0), wounds(0), buffs(0), armour(0) {
		}

		// Whatever base, buffs and armour don't explain (e.g. a pending change); 0 normally.
		int getOther() const {
			return max - base - buffs + armour;
		}

		// engine3's Vector wants these; the breakdown is never saved.
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

	class ArmourStat {
	public:
		String name;
		int resists[8];		// kinetic, energy, blast, heat, cold, electricity, acid, stun
		int encumbrance[3]; // health, action, mind

		ArmourStat() {
			for (int i = 0; i < 8; ++i)
				resists[i] = 0;

			for (int i = 0; i < 3; ++i)
				encumbrance[i] = 0;
		}

		// engine3's Vector wants these; the breakdown is never saved.
		bool toBinaryStream(ObjectOutputStream* stream) {
			return false;
		}

		bool parseFromBinaryStream(ObjectInputStream* stream) {
			return false;
		}
	};

	// ---- pure helpers (unit tested)

	static int applyCap(int value, int minCap, int maxCap);

	// "rifle_accuracy" -> "Rifle Accuracy"
	static String prettyName(const String& key);

	// Combat, Medical, Crafting, Entertainment or Other, from the mod's name.
	static String getCategory(const String& modName);

	// Short and long labels of a source type ("gear", "Gear").
	static String typeLabel(uint32 type, bool longLabel = false);

	// "Rifle Accuracy: 85 (skills 60, gear 15, buffs 10)"
	static String summaryLine(const ModStat& stat);

	// The detail window's lines for one mod.
	static void detailLines(const ModStat& stat, Vector<String>& lines);

	static String hamLine(const HamStat& stat);
	static void hamDetailLines(const HamStat& stat, Vector<String>& lines);
	static String armourLine(const ArmourStat& stat);
	static void armourDetailLines(const ArmourStat& stat, Vector<String>& lines);

	// Case-insensitive "does text contain filter" (an empty filter matches everything).
	static bool matches(const String& text, const String& filter);

	// ---- server side (StatBreakdown.cpp); the creature must be locked

	static void collectMods(CreatureObject* creature, Vector<ModStat>& out);
	static void collectHam(CreatureObject* creature, Vector<HamStat>& out);
	static void collectArmour(CreatureObject* creature, Vector<ArmourStat>& out);

	// The main window; filter narrows it to rows (or categories) containing the text.
	static void sendMainWindow(CreatureObject* creature, const String& filter);

	// The detail window for a row key from the main window ("mod:<name>", "ham:<n>", "armour:<n>").
	static void sendDetailWindow(CreatureObject* creature, const String& key, const String& filter);
};

#endif /* STATBREAKDOWN_H_ */
