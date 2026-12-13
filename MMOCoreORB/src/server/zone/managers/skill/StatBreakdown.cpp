/*
 * StatBreakdown.cpp
 *
 * Solo: see StatBreakdown.h.
 */

#include "StatBreakdown.h"

#include <algorithm>
#include <map>
#include <set>
#include <string>
#include <vector>

#include "server/zone/managers/skill/SkillModManager.h"
#include "server/zone/managers/stringid/StringIdManager.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/buffs/Buff.h"
#include "server/zone/objects/creature/variables/Skill.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/player/sui/messagebox/SuiMessageBox.h"
#include "server/zone/objects/player/sui/callbacks/StatBreakdownSuiCallback.h"
#include "server/zone/objects/tangible/wearables/ArmorObject.h"
#include "server/zone/objects/tangible/wearables/WearableObject.h"
#include "server/zone/objects/tangible/wearables/WearableContainerObject.h"
#include "server/zone/objects/tangible/weapon/WeaponObject.h"
#include "templates/params/creature/CreatureAttribute.h"

const uint32 StatBreakdown::TYPES[StatBreakdown::TYPECOUNT] = {
	StatBreakdown::TYPE_SKILLBOX, StatBreakdown::TYPE_TEMPLATE, StatBreakdown::TYPE_WEARABLE, StatBreakdown::TYPE_BUFF,
	StatBreakdown::TYPE_ABILITYBONUS, StatBreakdown::TYPE_STRUCTURE, StatBreakdown::TYPE_CITY, StatBreakdown::TYPE_DROID,
};

namespace {
	const char* const RESIST_NAMES[8] = {"Kinetic", "Energy", "Blast", "Heat", "Cold", "Electricity", "Acid", "Stun"};
	const char* const RESIST_SHORT[8] = {"kin", "ene", "bla", "hea", "col", "ele", "aci", "stu"};
	const char* const CATEGORIES[5] = {"Combat", "Medical", "Crafting", "Entertainment", "Other"};

	String signedValue(int value) {
		return value > 0 ? "+" + String::valueOf(value) : String::valueOf(value);
	}

	bool containsAny(const String& text, const char* const* words, int count) {
		for (int i = 0; i < count; ++i) {
			if (text.indexOf(words[i]) >= 0)
				return true;
		}

		return false;
	}

	// "@file:key" names (and items without a custom name) read through the server's string tables.
	String resolve(const String& name) {
		if (!name.beginsWith("@"))
			return name;

		String text = StringIdManager::instance()->getStringId(StringId(name)).toString();
		return text.isEmpty() ? name : text;
	}

	String lookup(const String& file, const String& key) {
		String text = StringIdManager::instance()->getStringId(StringId("@" + file + ":" + key)).toString();
		return text.isEmpty() ? StatBreakdown::prettyName(key) : text;
	}

	String timeLeft(float seconds) {
		if (seconds <= 0)
			return "";

		int total = (int)seconds;
		StringBuffer text;

		if (total >= 3600)
			text << (total / 3600) << "h " << ((total % 3600) / 60) << "m";
		else
			text << (total / 60) << ":" << ((total % 60) < 10 ? "0" : "") << (total % 60);

		return text.toString();
	}

	void sendBox(CreatureObject* creature, SuiBox* box) {
		ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

		if (ghost == nullptr)
			return;

		ghost->closeSuiWindowType(StatBreakdown::WINDOW_TYPE);
		ghost->addSuiBox(box);
		creature->sendMessage(box->generateMessage());
	}

	typedef std::map<std::string, std::vector<StatBreakdown::Part> > NamedParts;

	void addNamed(NamedParts& named, uint32 type, const String& source, const VectorMap<String, int>* mods, bool wearable) {
		if (mods == nullptr)
			return;

		for (int i = 0; i < mods->size(); ++i) {
			const String& name = mods->elementAt(i).getKey();
			int value = mods->elementAt(i).getValue();

			if (value == 0 || (wearable && SkillModManager::instance()->isWearableModDisabled(name)))
				continue;

			named[name.toCharArray()].push_back(StatBreakdown::Part(type, source, value));
		}
	}

	bool lessByDisplayName(const StatBreakdown::ModStat* a, const StatBreakdown::ModStat* b) {
		return a->displayName.compareTo(b->displayName) < 0;
	}
}

// ---------------------------------------------------------------- the model

int StatBreakdown::ModStat::getTotal() const {
	int total = 0;

	for (int i = 0; i < capped.size(); ++i)
		total += capped.elementAt(i).getValue();

	return total;
}

void StatBreakdown::ModStat::setType(uint32 type, int value, int minCap, int maxCap) {
	if (value == 0) {
		raw.drop(type);
		capped.drop(type);
		return;
	}

	raw.put(type, value);
	capped.put(type, applyCap(value, minCap, maxCap));
}

void StatBreakdown::ModStat::addPart(uint32 type, const String& source, int value) {
	parts.add(Part(type, source, value));
}

void StatBreakdown::ModStat::addUnexplainedParts() {
	for (int t = 0; t < TYPECOUNT; ++t) {
		uint32 type = TYPES[t];
		int named = 0;
		bool hasNamed = false;

		for (int i = 0; i < parts.size(); ++i) {
			if (parts.get(i).type == type) {
				named += parts.get(i).value;
				hasNamed = true;
			}
		}

		int missing = raw.get(type) - named;

		if (missing == 0)
			continue;

		addPart(type, hasNamed ? "Other " + typeLabel(type) : typeLabel(type, true), missing);
	}
}

bool StatBreakdown::ModStat::isEmpty() const {
	for (int i = 0; i < raw.size(); ++i) {
		if (raw.elementAt(i).getValue() != 0)
			return false;
	}

	return parts.size() == 0;
}

// ---------------------------------------------------------------- pure helpers

int StatBreakdown::applyCap(int value, int minCap, int maxCap) {
	// Same rule as SkillModList: a type is capped only when both its min and max are set.
	if (maxCap == 0 || minCap == 0)
		return value;

	return value >= 0 ? Math::min(value, maxCap) : Math::max(value, minCap);
}

String StatBreakdown::prettyName(const String& key) {
	StringBuffer out;
	bool startOfWord = true;

	for (int i = 0; i < key.length(); ++i) {
		char ch = key.charAt(i);

		if (ch == '_') {
			out << ' ';
			startOfWord = true;
			continue;
		}

		if (startOfWord && ch >= 'a' && ch <= 'z')
			ch = ch - 'a' + 'A';

		out << ch;
		startOfWord = false;
	}

	return out.toString();
}

String StatBreakdown::getCategory(const String& modName) {
	static const char* const entertainment[] = {"dance", "music", "instrument", "entertain", "image_design", "hair", "markings", "body_", "face_", "performance"};
	static const char* const medical[] = {"heal", "medic", "medicine", "diagnose", "wound", "injury", "stabiliz", "dose", "cure", "disease", "poison", "revive", "resuscitat"};
	static const char* const crafting[] = {"assembly", "experimentation", "crafting", "customization", "survey", "harvest", "forag", "merchant", "manufactur", "resource", "spice", "droid_", "armor_repair"};
	static const char* const combat[] = {"accuracy", "speed", "defense", "damage", "block", "dodge", "counterattack", "posture", "aim", "_hit", "intimidat",
		"warcry", "berserk", "knockdown", "dizzy", "blind", "stun", "camouflage", "mask_scent", "tame", "trap", "keep_creature", "attack", "melee", "ranged",
		"saber", "pistol", "rifle", "carbine", "polearm", "unarmed", "onehand", "twohand", "heavy", "thrown", "grenade", "mine", "sniper", "snipe", "taunt",
		"bleed", "burst", "feign", "armor", "toughness", "resist", "range", "cover", "slope", "force", "jedi"};

	String name = modName.toLowerCase();

	if (containsAny(name, entertainment, sizeof(entertainment) / sizeof(entertainment[0])))
		return "Entertainment";

	if (containsAny(name, medical, sizeof(medical) / sizeof(medical[0])))
		return "Medical";

	if (containsAny(name, crafting, sizeof(crafting) / sizeof(crafting[0])))
		return "Crafting";

	if (containsAny(name, combat, sizeof(combat) / sizeof(combat[0])))
		return "Combat";

	return "Other";
}

String StatBreakdown::typeLabel(uint32 type, bool longLabel) {
	switch (type) {
	case TYPE_SKILLBOX:
		return longLabel ? "Skills" : "skills";
	case TYPE_TEMPLATE:
		return longLabel ? "Species" : "species";
	case TYPE_WEARABLE:
		return longLabel ? "Gear" : "gear";
	case TYPE_BUFF:
		return longLabel ? "Buffs" : "buffs";
	case TYPE_ABILITYBONUS:
		return longLabel ? "Ability bonus" : "ability";
	case TYPE_STRUCTURE:
		return longLabel ? "Building" : "building";
	case TYPE_CITY:
		return longLabel ? "City" : "city";
	case TYPE_DROID:
		return longLabel ? "Droid" : "droid";
	default:
		return longLabel ? "Other" : "other";
	}
}

String StatBreakdown::summaryLine(const ModStat& stat) {
	StringBuffer line;
	line << stat.displayName << ": " << stat.getTotal();

	StringBuffer sources;
	int count = 0;

	for (int t = 0; t < TYPECOUNT; ++t) {
		uint32 type = TYPES[t];
		int raw = stat.raw.get(type);

		if (raw == 0)
			continue;

		if (count++ > 0)
			sources << ", ";

		sources << typeLabel(type) << " " << raw;

		int capped = stat.capped.get(type);

		if (capped != raw)
			sources << " (cap " << capped << ")";
	}

	if (count > 0)
		line << "  (" << sources.toString() << ")";

	return line.toString();
}

void StatBreakdown::detailLines(const ModStat& stat, Vector<String>& lines) {
	lines.add(stat.displayName + ": " + String::valueOf(stat.getTotal()));

	for (int t = 0; t < TYPECOUNT; ++t) {
		uint32 type = TYPES[t];
		int raw = stat.raw.get(type);
		int partCount = 0;

		for (int i = 0; i < stat.parts.size(); ++i) {
			if (stat.parts.get(i).type == type)
				++partCount;
		}

		if (raw == 0 && partCount == 0)
			continue;

		StringBuffer head;
		head << typeLabel(type, true) << ": " << raw;

		int capped = stat.capped.get(type);

		if (capped != raw)
			head << ", counts as " << capped << " (the " << typeLabel(type) << " cap)";

		lines.add(" ");
		lines.add(head.toString());

		for (int i = 0; i < stat.parts.size(); ++i) {
			const Part& part = stat.parts.get(i);

			if (part.type == type)
				lines.add("    " + part.source + ": " + signedValue(part.value));
		}
	}
}

String StatBreakdown::hamLine(const HamStat& stat) {
	StringBuffer line;
	line << stat.displayName << ": " << stat.max << "  (base " << stat.base;

	if (stat.buffs != 0)
		line << ", buffs " << signedValue(stat.buffs);

	if (stat.armour != 0)
		line << ", armour " << signedValue(-stat.armour);

	if (stat.getOther() != 0)
		line << ", other " << signedValue(stat.getOther());

	line << ")";

	if (stat.wounds != 0)
		line << "  wounds " << stat.wounds;

	return line.toString();
}

void StatBreakdown::hamDetailLines(const HamStat& stat, Vector<String>& lines) {
	lines.add(stat.displayName + ": " + String::valueOf(stat.max) + " max, " + String::valueOf(stat.current) + " now");
	lines.add(" ");
	lines.add("Base: " + String::valueOf(stat.base));

	if (stat.buffs != 0) {
		lines.add("Buffs: " + signedValue(stat.buffs));

		for (int i = 0; i < stat.buffParts.size(); ++i)
			lines.add("    " + stat.buffParts.get(i).source + ": " + signedValue(stat.buffParts.get(i).value));
	}

	if (stat.armour != 0)
		lines.add("Armour encumbrance: " + signedValue(-stat.armour));

	if (stat.getOther() != 0)
		lines.add("Other: " + signedValue(stat.getOther()));

	if (stat.wounds != 0) {
		lines.add(" ");
		lines.add("Wounds: " + String::valueOf(stat.wounds) + " (usable max " + String::valueOf(stat.max - stat.wounds) + ")");
	}
}

String StatBreakdown::armourLine(const ArmourStat& stat) {
	StringBuffer line;
	line << stat.name << ":";

	for (int i = 0; i < 8; ++i)
		line << " " << RESIST_SHORT[i] << " " << stat.resists[i];

	line << "  enc " << stat.encumbrance[0] << "/" << stat.encumbrance[1] << "/" << stat.encumbrance[2];
	return line.toString();
}

void StatBreakdown::armourDetailLines(const ArmourStat& stat, Vector<String>& lines) {
	lines.add(stat.name);
	lines.add(" ");

	for (int i = 0; i < 8; ++i)
		lines.add(String(RESIST_NAMES[i]) + ": " + String::valueOf(stat.resists[i]) + "%");

	lines.add(" ");
	lines.add("Encumbrance: health " + String::valueOf(stat.encumbrance[0]) + ", action " + String::valueOf(stat.encumbrance[1]) + ", mind " + String::valueOf(stat.encumbrance[2]));
}

bool StatBreakdown::matches(const String& text, const String& filter) {
	if (filter.isEmpty())
		return true;

	return text.toLowerCase().indexOf(filter.toLowerCase()) >= 0;
}

// ---------------------------------------------------------------- reading a creature

void StatBreakdown::collectMods(CreatureObject* creature, Vector<ModStat>& out) {
	NamedParts named;

	// Skills learned.
	const SkillList* skillList = creature->getSkillList();

	for (int i = 0; skillList != nullptr && i < skillList->size(); ++i) {
		Reference<Skill*> skill = skillList->get(i);

		if (skill != nullptr)
			addNamed(named, TYPE_SKILLBOX, lookup("skl_n", skill->getSkillName()), skill->getSkillModifiers(), false);
	}

	// Worn gear and the weapon (the same walk as SkillModManager::verifyWearableSkillMods).
	SortedVector<uint64> seen;
	seen.setNoDuplicateInsertPlan();

	for (int i = 0; i < creature->getSlottedObjectsSize(); ++i) {
		ManagedReference<TangibleObject*> object = creature->getSlottedObject(i).castTo<TangibleObject*>();

		if (object == nullptr || seen.contains(object->getObjectID()))
			continue;

		seen.put(object->getObjectID());

		String name = resolve(object->getDisplayedName());
		const VectorMap<String, int>* wearableMods = nullptr;

		if (object->isWearableObject())
			wearableMods = cast<WearableObject*>(object.get())->getWearableSkillMods();
		else if (object->isWearableContainerObject())
			wearableMods = cast<WearableContainerObject*>(object.get())->getWearableSkillMods();
		else if (object->isWeaponObject())
			wearableMods = cast<WeaponObject*>(object.get())->getWearableSkillMods();
		else
			continue;

		addNamed(named, TYPE_WEARABLE, name, wearableMods, true);
		addNamed(named, TYPE_WEARABLE, name, object->getTemplateSkillMods(), true);
	}

	// Buffs, with the time they have left.
	const BuffList* buffList = creature->getBuffList();

	for (int i = 0; buffList != nullptr && i < buffList->getBuffListSize(); ++i) {
		ManagedReference<Buff*> buff = buffList->getBuffByIndex(i);

		if (buff == nullptr)
			continue;

		String name = resolve(buff->getBuffName());

		if (!name.beginsWith("@"))
			name = prettyName(name);

		String left = timeLeft(buff->getTimeLeft());

		if (!left.isEmpty())
			name = name + " (" + left + " left)";

		addNamed(named, TYPE_BUFF, name, buff->getSkillModifiers(), false);
	}

	// Every mod name: the ones the client sees, plus any a named source gives.
	std::set<std::string> names;
	SkillModList* list = creature->getSkillModList();

	for (int i = 0; list != nullptr && i < list->size(); ++i)
		names.insert(list->getKeyAt(i).toCharArray());

	for (NamedParts::const_iterator it = named.begin(); it != named.end(); ++it)
		names.insert(it->first);

	SkillModManager* manager = SkillModManager::instance();

	for (std::set<std::string>::const_iterator it = names.begin(); it != names.end(); ++it) {
		String name(it->c_str());
		ModStat stat;
		stat.name = name;
		stat.displayName = lookup("stat_n", name);

		for (int t = 0; t < TYPECOUNT; ++t) {
			uint32 type = TYPES[t];
			stat.setType(type, creature->getSkillModOfType(name, type), manager->getMinSkill(type), manager->getMaxSkill(type));
		}

		NamedParts::const_iterator parts = named.find(*it);

		if (parts != named.end()) {
			for (size_t i = 0; i < parts->second.size(); ++i)
				stat.addPart(parts->second[i].type, parts->second[i].source, parts->second[i].value);
		}

		stat.addUnexplainedParts();

		if (!stat.isEmpty())
			out.add(stat);
	}
}

void StatBreakdown::collectHam(CreatureObject* creature, Vector<HamStat>& out) {
	const BuffList* buffList = creature->getBuffList();

	for (uint8 attribute = 0; attribute < CreatureAttribute::ARRAYSIZE; ++attribute) {
		HamStat stat;
		stat.attribute = attribute;
		stat.displayName = CreatureAttribute::getName(attribute, true);
		stat.base = creature->getBaseHAM(attribute);
		stat.max = creature->getMaxHAM(attribute);
		stat.current = creature->getHAM(attribute);
		stat.wounds = creature->getWounds(attribute);

		for (int i = 0; buffList != nullptr && i < buffList->getBuffListSize(); ++i) {
			ManagedReference<Buff*> buff = buffList->getBuffByIndex(i);

			if (buff == nullptr)
				continue;

			const VectorMap<uint8, int>* mods = buff->getAttributeModifiers();

			if (mods == nullptr || !mods->contains(attribute))
				continue;

			int value = mods->get(attribute);

			if (value == 0)
				continue;

			String name = resolve(buff->getBuffName());

			if (!name.beginsWith("@"))
				name = prettyName(name);

			String left = timeLeft(buff->getTimeLeft());

			if (!left.isEmpty())
				name = name + " (" + left + " left)";

			stat.buffs += value;
			stat.buffParts.add(Part(TYPE_BUFF, name, value));
		}

		// Armour encumbrance lowers the two secondary stats of each pool (PlayerManager::applyEncumbrancies).
		if (attribute == CreatureAttribute::STRENGTH || attribute == CreatureAttribute::CONSTITUTION)
			stat.armour = creature->getEncumbrance(CreatureEncumbrance::HEALTH);
		else if (attribute == CreatureAttribute::QUICKNESS || attribute == CreatureAttribute::STAMINA)
			stat.armour = creature->getEncumbrance(CreatureEncumbrance::ACTION);
		else if (attribute == CreatureAttribute::FOCUS || attribute == CreatureAttribute::WILLPOWER)
			stat.armour = creature->getEncumbrance(CreatureEncumbrance::MIND);

		out.add(stat);
	}
}

void StatBreakdown::collectArmour(CreatureObject* creature, Vector<ArmourStat>& out) {
	SortedVector<uint64> seen;
	seen.setNoDuplicateInsertPlan();

	for (int i = 0; i < creature->getSlottedObjectsSize(); ++i) {
		ManagedReference<SceneObject*> object = creature->getSlottedObject(i);

		if (object == nullptr || !object->isArmorObject() || seen.contains(object->getObjectID()))
			continue;

		seen.put(object->getObjectID());

		ArmorObject* armor = cast<ArmorObject*>(object.get());

		if (armor == nullptr)
			continue;

		ArmourStat stat;
		stat.name = resolve(armor->getDisplayedName());
		stat.resists[0] = (int)armor->getKinetic();
		stat.resists[1] = (int)armor->getEnergy();
		stat.resists[2] = (int)armor->getBlast();
		stat.resists[3] = (int)armor->getHeat();
		stat.resists[4] = (int)armor->getCold();
		stat.resists[5] = (int)armor->getElectricity();
		stat.resists[6] = (int)armor->getAcid();
		stat.resists[7] = (int)armor->getStun();
		stat.encumbrance[0] = armor->getHealthEncumbrance();
		stat.encumbrance[1] = armor->getActionEncumbrance();
		stat.encumbrance[2] = armor->getMindEncumbrance();
		out.add(stat);
	}
}

// ---------------------------------------------------------------- windows

void StatBreakdown::sendMainWindow(CreatureObject* creature, const String& filter) {
	if (creature == nullptr || creature->getPlayerObject() == nullptr)
		return;

	Vector<HamStat> ham;
	Vector<ModStat> mods;
	Vector<ArmourStat> armour;

	collectHam(creature, ham);
	collectMods(creature, mods);
	collectArmour(creature, armour);

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, StatBreakdown::WINDOW_TYPE);
	Vector<String> keys;

	// A section's header goes in only when one of its rows does.
	String pendingHeader;

	auto addRow = [&](const String& section, const String& text, const String& key) {
		if (!matches(text, filter) && !matches(section, filter))
			return;

		if (!pendingHeader.isEmpty()) {
			box->addMenuItem(pendingHeader, 0);
			pendingHeader = "";
		}

		keys.add(key);
		box->addMenuItem(text, keys.size());
	};

	pendingHeader = "--- Health, action and mind ---";

	for (int i = 0; i < ham.size(); ++i)
		addRow("Health action mind ham", hamLine(ham.get(i)), "ham:" + String::valueOf(i));

	// Skill mods by category, then by name.
	for (int c = 0; c < 5; ++c) {
		std::vector<const ModStat*> rows;

		for (int i = 0; i < mods.size(); ++i) {
			if (getCategory(mods.get(i).name) == CATEGORIES[c])
				rows.push_back(&mods.get(i));
		}

		std::sort(rows.begin(), rows.end(), lessByDisplayName);

		pendingHeader = String("--- ") + CATEGORIES[c] + " ---";

		for (size_t i = 0; i < rows.size(); ++i)
			addRow(CATEGORIES[c], summaryLine(*rows[i]), "mod:" + rows[i]->name);
	}

	pendingHeader = "--- Armour ---";

	for (int i = 0; i < armour.size(); ++i)
		addRow("Armour armor resists", armourLine(armour.get(i)), "armour:" + String::valueOf(i));

	if (keys.size() == 0) {
		if (filter.isEmpty())
			creature->sendSystemMessage("You have no stats to show.");
		else
			creature->sendSystemMessage("No stat matches \"" + filter + "\". Type /stat on its own to see them all.");

		return;
	}

	box->setPromptTitle("Stats");

	StringBuffer prompt;
	prompt << "Every stat you have and where it comes from. Pick a line and press Details.\n";
	prompt << "Search: /stat <word>, for example /stat rifle or /stat medical.";

	if (!filter.isEmpty())
		prompt << "\n\nShowing the stats that match \"" << filter << "\".";

	box->setPromptText(prompt.toString());
	box->setOkButton(true, "Details");
	box->setCancelButton(true, "@cancel");
	box->setCallback(new StatBreakdownSuiCallback(creature->getZoneServer(), StatBreakdownSuiCallback::MAIN, keys, filter));

	sendBox(creature, box);
}

void StatBreakdown::sendDetailWindow(CreatureObject* creature, const String& key, const String& filter) {
	if (creature == nullptr || creature->getPlayerObject() == nullptr)
		return;

	Vector<String> lines;
	String title = "Stat";

	if (key.beginsWith("mod:")) {
		String name = key.subString(4);
		Vector<ModStat> mods;
		collectMods(creature, mods);

		for (int i = 0; i < mods.size(); ++i) {
			if (mods.get(i).name == name) {
				detailLines(mods.get(i), lines);
				title = mods.get(i).displayName;
				break;
			}
		}
	} else if (key.beginsWith("ham:")) {
		int index = Integer::valueOf(key.subString(4));
		Vector<HamStat> ham;
		collectHam(creature, ham);

		if (index >= 0 && index < ham.size()) {
			hamDetailLines(ham.get(index), lines);
			title = ham.get(index).displayName;
		}
	} else if (key.beginsWith("armour:")) {
		int index = Integer::valueOf(key.subString(7));
		Vector<ArmourStat> armour;
		collectArmour(creature, armour);

		if (index >= 0 && index < armour.size()) {
			armourDetailLines(armour.get(index), lines);
			title = armour.get(index).name;
		}
	}

	if (lines.size() == 0) {
		// The stat went away since the list was made (a buff ran out, gear came off): show the list again.
		sendMainWindow(creature, filter);
		return;
	}

	StringBuffer text;

	for (int i = 0; i < lines.size(); ++i)
		text << (i > 0 ? "\n" : "") << lines.get(i);

	ManagedReference<SuiMessageBox*> box = new SuiMessageBox(creature, StatBreakdown::WINDOW_TYPE);
	box->setPromptTitle(title);
	box->setPromptText(text.toString());
	box->setOkButton(true, "Back");
	box->setCancelButton(true, "@cancel");
	box->setCallback(new StatBreakdownSuiCallback(creature->getZoneServer(), StatBreakdownSuiCallback::DETAIL, Vector<String>(), filter));

	sendBox(creature, box);
}
