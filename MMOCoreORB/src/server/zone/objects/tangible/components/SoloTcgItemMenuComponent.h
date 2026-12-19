/*
 * SoloTcgItemMenuComponent.h
 *
 * Solo (goal 7, nge_tcg_items mod; Claude 2026-12-12): the TCG consumables, reusable buff items, beast items, instant
 * travel vehicles (ITVs) and familiars, translated to pre-CU. One table, keyed by the item's template:
 *
 * - XP for an hour (Han's Hydrospanner and others): the food XP buff (xp_increase, buff "food.xp_increase"), so it does
 *   not stack with Ormachek. NGE's "level 90 gets a collection item" has no pre-CU meaning and is dropped.
 * - Instant XP (Lepese Dictionary and others, NGE: a share of the next level): pick one of your next skill boxes and
 *   get that share of its XP cost, in its XP type. Jedi and Force-sensitive boxes are not offered.
 * - Faction points (HH-15 Torpedo Warhead, Rocket Launcher, NGE: GCW points): a buff that raises faction standing gains
 *   (solo_faction_increase, read in PlayerObjectImplementation::increaseFactionStanding).
 * - Sampling (Falleen's Fist): a buff on private_spec_samplesize (the city sample-size bonus) for an hour.
 * - Wookiee Ceremonial Pipe (NGE: a collection item): a random TCG decoration.
 * - Naboo Signaling Unit (NGE: clears an instance lockout): clears the cooldowns of your reusable TCG items.
 * - Reusable combat buffs (Gorax Ear and others): +250 Health and Action and one more pool for 3 minutes, 1 hour
 *   cooldown; they share one buff so they don't stack. Wampa Arm: bigger. Yoda Soup: mind pools. Gargan's Hands:
 *   dance healing.
 * - Beast items (pre-CU creature pets): Auto Beast Feeder heals your pet; Beast Muzzle / Shock Collar make it smaller /
 *   larger for 30 minutes.
 * - ITVs: Solar Sailer -> your declared residence; Slave I -> residence or a shuttleport/starport of this planet;
 *   G9 Rigger -> up to 3 saved spots; Twin Pod Cloud Car -> up to 2 saved spots, travels only when placed in a house
 *   (anyone in the house may use it; it reads the house owner's saved spots). 5 minute shared cooldown, not in combat.
 * - Familiars: call or dismiss a non-combat follower (creature solo_familiar_<kind>). Not saved: gone on logout.
 *
 * Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOTCGITEMMENUCOMPONENT_H_
#define SOLOTCGITEMMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/ai/AiAgent.h"
#include "server/zone/objects/creature/buffs/Buff.h"
#include "server/zone/objects/creature/buffs/BuffType.h"
#include "server/zone/objects/creature/variables/Skill.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/player/sui/inputbox/SuiInputBox.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/objects/intangible/PetControlDevice.h"
#include "server/zone/managers/skill/SkillManager.h"
#include "server/zone/managers/player/PlayerManager.h"
#include "server/zone/managers/creature/CreatureManager.h"
#include "server/zone/managers/creature/PetManager.h"
#include "server/zone/managers/planet/PlanetManager.h"
#include "server/zone/managers/planet/PlanetTravelPoint.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "templates/params/creature/ObjectFlag.h"
#include "templates/params/creature/CreatureAttribute.h"

namespace SoloTcg {

enum Kind {
	XP_BUFF, XP_NEXT, FACTION_BUFF, SAMPLE_BUFF, RANDOM_DECOR, CLEAR_COOLDOWNS,
	STAT_BUFF, SOUP_BUFF, DANCE_BUFF, PET_FEED, PET_SIZE,
	ITV_HOME, ITV_SLAVE, ITV_SPOTS, ITV_HOUSE, FAMILIAR
};

struct Spec {
	const char* templ;    // server template
	Kind kind;
	int value;            // percent, or stat bonus, or size percent, or number of saved spots
	int extra;            // STAT_BUFF: the third pool (CreatureAttribute)
	const char* key;      // cooldown / saved-spot / familiar key
	int cooldown;         // seconds, 0 = none (consumables)
};

static const Spec SPECS[] = {
	{"object/tangible/tcg/series1/consumable_hans_hydrospanner.iff", XP_BUFF, 20, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_keelkana_tooth.iff", XP_BUFF, 40, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_mandalorian_strongbox.iff", XP_BUFF, 30, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_radtrooper_badge.iff", XP_BUFF, 10, 0, "", 0},
	{"object/tangible/tcg/series3/consumable_general_grievous_gutsack.iff", XP_BUFF, 20, 0, "", 0},
	{"object/tangible/tcg/series5/consumable_klorri_clan_shield.iff", XP_BUFF, 30, 0, "", 0},
	{"object/tangible/tcg/series6/consumable_ponda_baba_arm.iff", XP_BUFF, 20, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_lepese_dictionary.iff", XP_NEXT, 20, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_nuna_ball_advertisement.iff", XP_NEXT, 10, 0, "", 0},
	{"object/tangible/tcg/series1/consumable_versafunction88_datapad.iff", XP_NEXT, 15, 0, "", 0},
	{"object/tangible/tcg/series4/consumable_t16_toy.iff", XP_NEXT, 20, 0, "", 0},
	{"object/tangible/tcg/series3/consumable_hh_15_torpedo_warhead.iff", FACTION_BUFF, 10, 0, "", 0},
	{"object/tangible/tcg/series7/consumable_rocket_launcher.iff", FACTION_BUFF, 15, 0, "", 0},
	{"object/tangible/tcg/series4/consumable_falleens_fist.iff", SAMPLE_BUFF, 50, 0, "", 0},
	{"object/tangible/tcg/series3/consumable_wookiee_ceremonial_pipe.iff", RANDOM_DECOR, 0, 0, "", 0},
	{"object/tangible/tcg/series5/consumable_signal_unit.iff", CLEAR_COOLDOWNS, 0, 0, "", 0},
	{"object/tangible/tcg/series1/reuseable_buff_item_gorax_ear.iff", STAT_BUFF, 250, CreatureAttribute::MIND, "solo_tcg_gorax", 3600},
	{"object/tangible/tcg/series1/reuseable_buff_item_tusken_talisman.iff", STAT_BUFF, 250, CreatureAttribute::STRENGTH, "solo_tcg_muur", 3600},
	{"object/tangible/tcg/series1/reuseable_buff_item_sanyassan_skull.iff", STAT_BUFF, 250, CreatureAttribute::QUICKNESS, "solo_tcg_sanyassan", 3600},
	{"object/tangible/tcg/series1/reuseable_buff_item_morgukai_shadow_scroll.iff", STAT_BUFF, 250, CreatureAttribute::CONSTITUTION, "solo_tcg_morgukai", 3600},
	{"object/tangible/tcg/series8/reuseable_buff_wampa_arm.iff", STAT_BUFF, 400, CreatureAttribute::STRENGTH, "solo_tcg_wampa", 7200},
	{"object/tangible/tcg/series8/reuseable_yodas_soup.iff", SOUP_BUFF, 250, 0, "solo_tcg_soup", 3600},
	{"object/tangible/tcg/series3/reuseable_buff_gargans_hands_of_seduction.iff", DANCE_BUFF, 15, 0, "solo_tcg_gargan", 3600},
	{"object/tangible/tcg/series6/reuseable_buff_item_auto_feeder.iff", PET_FEED, 0, 0, "solo_tcg_feeder", 1800},
	{"object/tangible/tcg/series6/reuseable_buff_item_beast_muzzle.iff", PET_SIZE, 75, 0, "solo_tcg_muzzle", 1800},
	{"object/tangible/tcg/series6/reuseable_buff_item_shock_collar.iff", PET_SIZE, 125, 0, "solo_tcg_collar", 1800},
	{"object/tangible/tcg/series4/instant_travel_terminal_home.iff", ITV_HOME, 0, 0, "", 0},
	{"object/tangible/tcg/series8/instant_travel_terminal_slave1.iff", ITV_SLAVE, 0, 0, "", 0},
	{"object/tangible/tcg/series4/instant_travel_terminal_location.iff", ITV_SPOTS, 3, 0, "rigger", 0},
	{"object/tangible/tcg/series6/itv_cloud_car.iff", ITV_HOUSE, 2, 0, "cloudcar", 0},
	{"object/tangible/tcg/series7/familiar_deed_hutt_fighter.iff", FAMILIAR, 0, 0, "hutt_fighter", 0},
	{"object/tangible/tcg/series7/familiar_deed_tie_fighter.iff", FAMILIAR, 0, 0, "tie_fighter", 0},
	{"object/tangible/tcg/series7/familiar_deed_xwing_fighter.iff", FAMILIAR, 0, 0, "xwing_fighter", 0},
	{"object/tangible/tcg/series8/familiar_deed_swow_speeder.iff", FAMILIAR, 0, 0, "snow_speeder", 0},
};

static const char* const REUSABLE_COOLDOWNS[] = {
	"solo_tcg_gorax", "solo_tcg_muur", "solo_tcg_sanyassan", "solo_tcg_morgukai", "solo_tcg_wampa", "solo_tcg_soup",
	"solo_tcg_gargan", "solo_tcg_feeder", "solo_tcg_muzzle", "solo_tcg_collar",
};

// Wookiee Ceremonial Pipe: one of these (TCG decorations from the nge_tcg mod)
static const char* const DECOR[] = {
	"object/tangible/tcg/series7/decorative_atst_chair.iff", "object/tangible/tcg/series1/decorative_display_case_02.iff",
	"object/tangible/tcg/series4/decorative_chewbacca_statuette.iff", "object/tangible/tcg/series1/decorative_chon_bust.iff",
	"object/tangible/tcg/series8/decorative_bespin_shelves.iff", "object/tangible/tcg/series1/decorative_dooku_bust.iff",
	"object/tangible/tcg/series8/decorative_dagobah_garden.iff", "object/tangible/tcg/series1/decorative_statuette_darth_vader.iff",
	"object/tangible/tcg/series5/decorative_deathstar_hologram.iff", "object/tangible/tcg/series1/decorative_drink_dispenser.iff",
	"object/tangible/tcg/series3/decorative_emperor_palpatine_statuette.iff", "object/tangible/tcg/series1/decorative_fish_tank.iff",
	"object/tangible/tcg/series5/decorative_galactic_hunters_poster.iff", "object/tangible/tcg/series8/decorative_bespin_glass_sculpture.iff",
	"object/tangible/tcg/series4/decorative_han_solo_statuette.iff", "object/tangible/tcg/series3/decorative_hoth_travel_advertisement.iff",
	"object/tangible/tcg/series1/decorative_jedi_library_bookshelf.iff", "object/tangible/tcg/series4/decorative_kashyyyk_travel_advertisement.iff",
	"object/tangible/tcg/series1/decorative_indoor_fountain_01.iff", "object/tangible/tcg/series1/decorative_indoor_garden_01.iff",
	"object/tangible/tcg/series5/decorative_skywalker_statuette.iff", "object/tangible/tcg/series3/decorative_mandalorian_skull_banner.iff",
	"object/tangible/tcg/series4/decorative_tcg_rug_01.iff", "object/tangible/tcg/series6/decorative_house_lamp.iff",
	"object/tangible/tcg/series1/decorative_painting_jedi_crest.iff",
};

static const char* const ITV_COOLDOWN = "solo_tcg_itv";
static const int ITV_COOLDOWN_MS = 5 * 60 * 1000;
static const char* const ITV_DATA = "solo_tcg_itv";

inline const Spec* findSpec(uint32 crc) {
	for (const auto& spec : SPECS) {
		if (String(spec.templ).hashCode() == crc)
			return &spec;
	}

	return nullptr;
}

// ---- saved ITV spots: "name|zone|x|z|y" in the player's screenplay data ----

inline String spotVariable(const Spec* spec, SceneObject* item, int slot) {
	String key = spec->key;

	if (spec->kind == ITV_HOUSE)
		key = key + String::valueOf(item->getObjectID());

	return key + "_" + String::valueOf(slot);
}

inline bool readSpot(PlayerObject* ghost, const String& variable, String& name, String& zone, float& x, float& z, float& y) {
	if (ghost == nullptr)
		return false;

	String data = ghost->getScreenPlayData(ITV_DATA, variable);

	if (data.isEmpty())
		return false;

	StringTokenizer tok(data);
	tok.setDelimeter("|");

	if (!tok.hasMoreTokens())
		return false;

	tok.getStringToken(name);

	if (!tok.hasMoreTokens())
		return false;

	tok.getStringToken(zone);

	if (!tok.hasMoreTokens())
		return false;

	x = tok.getFloatToken();

	if (!tok.hasMoreTokens())
		return false;

	z = tok.getFloatToken();

	if (!tok.hasMoreTokens())
		return false;

	y = tok.getFloatToken();
	return true;
}

// ---- travel ----

inline bool canTravel(CreatureObject* player) {
	if (player->isInCombat()) {
		player->sendSystemMessage("You can't call your ITV while in combat.");
		return false;
	}

	if (player->isDead() || player->isIncapacitated())
		return false;

	Zone* zone = player->getZone();

	if (zone == nullptr || zone->isSpaceZone()) {
		player->sendSystemMessage("Your ITV can't reach you here.");
		return false;
	}

	ManagedReference<SceneObject*> root = player->getRootParent();

	if (root != nullptr && root->isShipObject()) {
		player->sendSystemMessage("Your ITV can't reach you here.");
		return false;
	}

	if (!player->checkCooldownRecovery(ITV_COOLDOWN)) {
		const Time* left = player->getCooldownTime(ITV_COOLDOWN);
		int seconds = left != nullptr ? (int) (-left->miliDifference() / 1000) : 0;
		player->sendSystemMessage("Your ITV is still refueling: " + String::valueOf(seconds / 60) + " min " + String::valueOf(seconds % 60) + " s.");
		return false;
	}

	return true;
}

inline void travel(CreatureObject* player, const String& zoneName, float x, float z, float y, const String& label) {
	if (!canTravel(player))
		return;

	ZoneServer* zoneServer = player->getZoneServer();

	if (zoneServer == nullptr || zoneServer->getZone(zoneName) == nullptr) {
		player->sendSystemMessage("That destination is out of reach right now.");
		return;
	}

	if (player->isRidingMount())
		player->executeObjectControllerAction(STRING_HASHCODE("dismount"));

	player->addCooldown(ITV_COOLDOWN, ITV_COOLDOWN_MS);
	player->sendSystemMessage("Your ITV takes you to " + label + ".");
	player->switchZone(zoneName, x, z, y, 0);
}

inline bool residence(CreatureObject* player, String& zoneName, Vector3& point) {
	PlayerObject* ghost = player->getPlayerObject();

	if (ghost == nullptr || ghost->getDeclaredResidence() == 0) {
		player->sendSystemMessage("@tcg:no_residence_home_itv"); // You must have a declared residence in order to use this ITV.
		return false;
	}

	ManagedReference<SceneObject*> obj = player->getZoneServer()->getObject(ghost->getDeclaredResidence());

	if (obj == nullptr || !obj->isBuildingObject() || obj->getZone() == nullptr) {
		player->sendSystemMessage("@tcg:invalid_home_itv_location");
		return false;
	}

	BuildingObject* building = obj.castTo<BuildingObject*>();
	zoneName = building->getZone()->getZoneName();
	point = building->getEjectionPoint();
	return true;
}

// ---- the windows ----

class SuiCallbackImpl : public SuiCallback {
public:
	enum Mode { PICK_SKILL, PICK_DESTINATION, PICK_SLOT, NAME_SPOT };

private:
	int mode;
	Vector<String> rows;   // PICK_SKILL: skill names; PICK_DESTINATION: "zone|x|z|y|label"
	int slot;

public:
	SuiCallbackImpl(ZoneServer* server, int mode, const Vector<String>& rows, int slot = 0) : SuiCallback(server), mode(mode), rows(rows), slot(slot) {
	}

	void run(CreatureObject* player, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args);
};

inline void awardNextSkillShare(CreatureObject* player, SceneObject* item, const Spec* spec, const String& skillName);

inline int nextSkillShare(const Skill* skill, int percent) {
	return static_cast<int>(static_cast<int64>(skill->getXpCost()) * percent / 100);
}

inline void collectNextSkills(CreatureObject* player, const Skill* node, Vector<String>& out, int depth, int percent) {
	if (node == nullptr || depth > 12 || out.size() >= 30)
		return;

	const String& name = node->getSkillName();
	const String& xpType = node->getXpType();

	if (!name.isEmpty() && nextSkillShare(node, percent) > 0 && !xpType.isEmpty() && xpType != "unobtainable" &&
			!node->isGodOnly() && !player->hasSkill(name) &&
			!xpType.beginsWith("jedi") && !xpType.beginsWith("force") && !xpType.beginsWith("fs_") && !name.beginsWith("force_") &&
			SkillManager::instance()->fulfillsSkillPrerequisites(name, player) && !out.contains(name)) {
		out.add(name);
	}

	for (int c = 0; c < node->getTotalChildren(); ++c)
		collectNextSkills(player, node->getChildNode(c), out, depth + 1, percent);
}

// The boxes you could learn next (prerequisites met) that cost XP. The skill tree's root is private in SkillManager,
// so climb to it from any box you own.
inline Vector<String> nextSkills(CreatureObject* player, int percent) {
	Vector<String> out;
	const SkillList* list = player->getSkillList();
	const Skill* root = nullptr;

	for (int i = 0; i < list->size() && root == nullptr; ++i) {
		const Skill* s = list->get(i);

		while (s != nullptr && s->getParent() != nullptr)
			s = s->getParent();

		root = s;
	}

	collectNextSkills(player, root, out, 0, percent);
	return out;
}

inline void consume(SceneObject* item) {
	item->destroyObjectFromWorld(true);
	item->destroyObjectFromDatabase(true);
}

inline void addBuff(CreatureObject* player, const String& buffName, int seconds, const VectorMap<String, int>& skillMods, const VectorMap<uint8, int>& attributes, const String& startText) {
	uint32 crc = buffName.hashCode();

	if (player->hasBuff(crc))
		player->removeBuff(crc);

	ManagedReference<Buff*> buff = new Buff(player, crc, seconds, BuffType::OTHER);
	Locker locker(buff);

	for (int i = 0; i < skillMods.size(); ++i)
		buff->setSkillModifier(skillMods.elementAt(i).getKey(), skillMods.elementAt(i).getValue());

	for (int i = 0; i < attributes.size(); ++i)
		buff->setAttributeModifier(attributes.elementAt(i).getKey(), attributes.elementAt(i).getValue());

	player->addBuff(buff);
	player->sendSystemMessage(startText);
}

inline AiAgent* activeCreaturePet(CreatureObject* player) {
	PlayerObject* ghost = player->getPlayerObject();

	if (ghost == nullptr)
		return nullptr;

	for (int i = 0; i < ghost->getActivePetsSize(); ++i) {
		ManagedReference<AiAgent*> pet = ghost->getActivePet(i);

		if (pet == nullptr)
			continue;

		ManagedReference<PetControlDevice*> device = pet->getControlDevice().get().castTo<PetControlDevice*>();

		if (device != nullptr && device->getPetType() == PetManager::CREATUREPET)
			return pet.get();
	}

	return nullptr;
}

// ---- familiars ----

class FamiliarTask : public Task {
	ManagedWeakReference<CreatureObject*> player;
	ManagedWeakReference<AiAgent*> familiar;
	String creatureTemplate;

public:
	FamiliarTask(CreatureObject* owner, const String& templ) : player(owner), creatureTemplate(templ) {
	}

	static Mutex& registryMutex() {
		static Mutex mutex;
		return mutex;
	}

	static HashTable<uint64, Reference<FamiliarTask*> >& registry() {
		static HashTable<uint64, Reference<FamiliarTask*> > table;
		return table;
	}

	static Reference<FamiliarTask*> find(uint64 playerID) {
		Locker locker(&registryMutex());
		return registry().get(playerID);
	}

	const String& getTemplate() const {
		return creatureTemplate;
	}

	void dismiss(uint64 playerID) {
		{
			Locker locker(&registryMutex());

			if (registry().get(playerID) == this)
				registry().remove(playerID);
		}

		ManagedReference<AiAgent*> npc = familiar.get();
		familiar = nullptr;

		if (npc != nullptr) {
			Locker locker(npc);
			npc->destroyObjectFromWorld(true);
		}
	}

	void spawnNear(CreatureObject* owner) {
		ManagedReference<AiAgent*> old = familiar.get();

		if (old != nullptr) {
			Locker locker(old);
			old->destroyObjectFromWorld(true);
		}

		familiar = nullptr;
		Zone* zone = owner->getZone();

		if (zone == nullptr || zone->isSpaceZone())
			return;

		ManagedReference<SceneObject*> parent = owner->getParent().get();
		uint64 parentID = (parent != nullptr && parent->isCellObject()) ? parent->getObjectID() : 0;

		if (parent != nullptr && !parent->isCellObject())
			return; // on a mount, in a vehicle or a ship: wait

		CreatureObject* npc = zone->getCreatureManager()->spawnCreature(creatureTemplate.hashCode(), 0, owner->getPositionX() + 1.5f,
				owner->getPositionZ(), owner->getPositionY() + 1.5f, parentID);

		if (npc == nullptr || !npc->isAiAgent()) {
			owner->sendSystemMessage("Your familiar can't come out right now.");
			return;
		}

		AiAgent* agent = npc->asAiAgent();
		Locker locker(agent);
		agent->addObjectFlag(ObjectFlag::FOLLOW);
		agent->setFollowObject(owner);
		familiar = agent;
	}

	void run() {
		ManagedReference<CreatureObject*> owner = player.get();

		PlayerObject* ownerGhost = owner != nullptr ? owner->getPlayerObject() : nullptr;

		if (owner == nullptr || owner->getZone() == nullptr || ownerGhost == nullptr || !ownerGhost->isOnline()) {
			dismiss(owner != nullptr ? owner->getObjectID() : 0);

			if (owner == nullptr) {
				// clean any registry entry that still points here
				Locker locker(&registryMutex());
				HashTableIterator<uint64, Reference<FamiliarTask*> > iter = registry().iterator();
				Vector<uint64> stale;

				while (iter.hasNext()) {
					uint64 key;
					Reference<FamiliarTask*> value;
					iter.getNextKeyAndValue(key, value);

					if (value == this)
						stale.add(key);
				}

				for (int i = 0; i < stale.size(); ++i)
					registry().remove(stale.get(i));
			}

			return;
		}

		ManagedReference<AiAgent*> npc = familiar.get();

		if (npc == nullptr || npc->getZone() != owner->getZone() || !npc->isInRange(owner, 64.f)) {
			spawnNear(owner);
		} else {
			Locker locker(npc);

			if (npc->getFollowObject().get() != owner)
				npc->setFollowObject(owner);
		}

		reschedule(3000);
	}
};

// ---- using an item ----

inline int useItem(SceneObject* item, CreatureObject* player, const Spec* spec, byte selectedID) {
	ZoneServer* zoneServer = player->getZoneServer();
	PlayerObject* ghost = player->getPlayerObject();

	if (zoneServer == nullptr || ghost == nullptr)
		return 0;

	bool inInventory = item->isASubChildOf(player);

	if (spec->cooldown > 0 && !player->checkCooldownRecovery(spec->key)) {
		const Time* left = player->getCooldownTime(spec->key);
		int seconds = left != nullptr ? (int) (-left->miliDifference() / 1000) : 0;
		player->sendSystemMessage("You can use that again in " + String::valueOf(seconds / 60) + " min " + String::valueOf(seconds % 60) + " s.");
		return 0;
	}

	VectorMap<String, int> mods;
	VectorMap<uint8, int> attrs;

	switch (spec->kind) {
	case XP_BUFF: {
		mods.put("xp_increase", spec->value);
		addBuff(player, "food.xp_increase", 3600, mods, attrs, "For the next hour you earn " + String::valueOf(spec->value) + "% more experience.");
		consume(item);
		break;
	}
	case FACTION_BUFF: {
		mods.put("solo_faction_increase", spec->value);
		addBuff(player, "solo.tcg.faction", 3600, mods, attrs, "For the next hour you earn " + String::valueOf(spec->value) + "% more faction standing.");
		consume(item);
		break;
	}
	case SAMPLE_BUFF: {
		mods.put("private_spec_samplesize", spec->value);
		addBuff(player, "solo.tcg.sample", 3600, mods, attrs, "For the next hour your resource samples are " + String::valueOf(spec->value) + "% larger.");
		consume(item);
		break;
	}
	case XP_NEXT: {
		Vector<String> skills = nextSkills(player, spec->value);

		if (skills.isEmpty()) {
			player->sendSystemMessage("There is no next skill box you could put this toward.");
			return 0;
		}

		ManagedReference<SuiListBox*> box = new SuiListBox(player, SuiWindowType::NONE);
		box->setPromptTitle("Instant Experience");
		box->setPromptText("Pick the skill box to put this toward. You get " + String::valueOf(spec->value) + "% of its experience cost, in its experience type.");
		box->setUsingObject(item);
		box->setCancelButton(true, "@cancel");

		for (int i = 0; i < skills.size(); ++i)
			box->addMenuItem("@skl_n:" + skills.get(i), i);

		box->setCallback(new SuiCallbackImpl(zoneServer, SuiCallbackImpl::PICK_SKILL, skills));
		ghost->addSuiBox(box);
		player->sendMessage(box->generateMessage());
		break;
	}
	case RANDOM_DECOR: {
		ManagedReference<SceneObject*> inventory = player->getInventory();

		if (inventory == nullptr || inventory->isContainerFullRecursive()) {
			player->sendSystemMessage("@error_message:inv_full");
			return 0;
		}

		const int count = sizeof(DECOR) / sizeof(DECOR[0]);
		String templ = DECOR[System::random(count - 1)];
		ManagedReference<SceneObject*> reward = zoneServer->createObject(templ.hashCode(), 1);

		if (reward == nullptr) {
			player->sendSystemMessage("Nothing comes of it this time.");
			return 0;
		}

		Locker rewardLocker(reward, player);

		if (!inventory->transferObject(reward, -1, true)) {
			reward->destroyObjectFromDatabase(true);
			return 0;
		}

		reward->sendTo(player, true);
		player->sendSystemMessage("Within the pipe's ceremony you find: " + reward->getDisplayedName() + ".");
		rewardLocker.release();
		consume(item);
		break;
	}
	case CLEAR_COOLDOWNS: {
		for (const char* name : REUSABLE_COOLDOWNS)
			player->addCooldown(name, 0);

		player->sendSystemMessage("Backup is on the way: your reusable TCG items are ready again.");
		consume(item);
		break;
	}
	case STAT_BUFF: {
		attrs.put(CreatureAttribute::HEALTH, spec->value);
		attrs.put(CreatureAttribute::ACTION, spec->value);
		attrs.put((uint8) spec->extra, spec->value);
		addBuff(player, "solo.tcg.combat", 180, mods, attrs, "You feel a surge of strength (3 minutes).");
		player->addCooldown(spec->key, spec->cooldown * 1000);
		break;
	}
	case SOUP_BUFF: {
		attrs.put(CreatureAttribute::MIND, spec->value);
		attrs.put(CreatureAttribute::FOCUS, spec->value);
		attrs.put(CreatureAttribute::WILLPOWER, spec->value);
		addBuff(player, "solo.tcg.soup", 900, mods, attrs, "The hearty soup clears your mind (15 minutes).");
		player->addCooldown(spec->key, spec->cooldown * 1000);
		break;
	}
	case DANCE_BUFF: {
		mods.put("healing_dance_mind", spec->value);
		mods.put("healing_dance_shock", spec->value);
		mods.put("healing_dance_wound", spec->value);
		addBuff(player, "solo.tcg.dance", 3600, mods, attrs, "A mesmerizing glow comes from your hands: your dancing heals better for an hour.");
		player->addCooldown(spec->key, spec->cooldown * 1000);
		break;
	}
	case PET_FEED: {
		ManagedReference<AiAgent*> pet = activeCreaturePet(player);

		if (pet == nullptr) {
			player->sendSystemMessage("Call out one of your creature pets first.");
			return 0;
		}

		Locker petLocker(pet, player);

		for (int i = 0; i < 9; i += 3)
			pet->healDamage(player, i, pet->getMaxHAM(i) - pet->getHAM(i), true, false);

		for (int i = 0; i < 9; ++i)
			pet->healWound(player, i, pet->getWounds(i), true, false);

		player->sendSystemMessage("@tcg:beast_auto_feeder_fed_beast");
		player->addCooldown(spec->key, spec->cooldown * 1000);
		break;
	}
	case PET_SIZE: {
		ManagedReference<AiAgent*> pet = activeCreaturePet(player);

		if (pet == nullptr) {
			player->sendSystemMessage("Call out one of your creature pets first.");
			return 0;
		}

		Locker petLocker(pet, player);
		float before = pet->getHeight();
		pet->setHeight(before * spec->value / 100.f, true);
		player->sendSystemMessage(spec->value < 100 ? "Your pet calms down and looks smaller (30 minutes)." : "Your pet bristles and looks bigger (30 minutes).");
		player->addCooldown(spec->key, spec->cooldown * 1000);

		ManagedReference<AiAgent*> petRef = pet;
		Core::getTaskManager()->scheduleTask([petRef, before] () {
			Locker locker(petRef);
			petRef->setHeight(before, true);
		}, "SoloTcgPetSizeLambda", 30 * 60 * 1000);
		break;
	}
	case ITV_HOME: {
		String zoneName;
		Vector3 point;

		if (residence(player, zoneName, point))
			travel(player, zoneName, point.getX(), point.getZ(), point.getY(), "your residence");

		break;
	}
	case ITV_SLAVE: {
		if (!canTravel(player)) // say it is refueling before the list, not after a pick
			return 0;

		Vector<String> rows;
		String zoneName;
		Vector3 point;
		PlayerObject* g = player->getPlayerObject();

		if (g != nullptr && g->getDeclaredResidence() != 0 && residence(player, zoneName, point))
			rows.add(zoneName + "|" + String::valueOf(point.getX()) + "|" + String::valueOf(point.getZ()) + "|" + String::valueOf(point.getY()) + "|your residence");

		Zone* zone = player->getZone();

		if (zone != nullptr && !zone->isSpaceZone()) {
			PlanetTravelPointList* points = zone->getPlanetManager()->getPlanetTravelPointList();

			if (points != nullptr) {
				for (int i = 0; i < points->size(); ++i) {
					Reference<PlanetTravelPoint*> ptp = points->get(i);

					if (ptp == nullptr)
						continue;

					Vector3 arrival = ptp->getArrivalPosition();
					rows.add(zone->getZoneName() + "|" + String::valueOf(arrival.getX()) + "|" + String::valueOf(arrival.getZ()) + "|" +
							String::valueOf(arrival.getY()) + "|" + ptp->getPointName());
				}
			}
		}

		if (rows.isEmpty()) {
			player->sendSystemMessage("Your ITV has nowhere to go from here.");
			return 0;
		}

		ManagedReference<SuiListBox*> box = new SuiListBox(player, SuiWindowType::NONE);
		box->setPromptTitle("@tcg:slave_itv_t");
		box->setPromptText("@tcg:slave_option_itv_d");
		box->setUsingObject(item);
		box->setCancelButton(true, "@cancel");

		for (int i = 0; i < rows.size(); ++i)
			box->addMenuItem(rows.get(i).subString(rows.get(i).lastIndexOf('|') + 1), i);

		box->setCallback(new SuiCallbackImpl(zoneServer, SuiCallbackImpl::PICK_DESTINATION, rows));
		ghost->addSuiBox(box);
		player->sendMessage(box->generateMessage());
		break;
	}
	case ITV_SPOTS:
	case ITV_HOUSE: {
		bool manage = selectedID == 21;

		if (spec->kind == ITV_HOUSE && !manage) {
			ManagedReference<SceneObject*> cell = item->getParent().get();

			if (inInventory || cell == nullptr || !cell->isCellObject()) {
				player->sendSystemMessage("Place the cloud car in your house first. To save destinations, use Manage Locations while you carry it.");
				return 0;
			}
		}

		if (spec->kind == ITV_HOUSE && manage && !inInventory) {
			player->sendSystemMessage("Pick the cloud car up and carry it to the spot you want to save.");
			return 0;
		}

		if (!manage && !canTravel(player))
			return 0;

		// whose saved spots: yours; for a cloud car standing in a house, the house owner's
		PlayerObject* source = ghost;
		ManagedReference<CreatureObject*> owner;

		if (spec->kind == ITV_HOUSE && !manage) {
			ManagedReference<SceneObject*> root = item->getRootParent();

			if (root != nullptr && root->isBuildingObject())
				owner = root.castTo<BuildingObject*>()->getOwnerCreatureObject();

			source = owner != nullptr ? owner->getPlayerObject() : nullptr;
		}

		Vector<String> rows;
		ManagedReference<SuiListBox*> box = new SuiListBox(player, SuiWindowType::NONE);
		box->setUsingObject(item);
		box->setCancelButton(true, "@cancel");

		for (int slot = 1; slot <= spec->value; ++slot) {
			String name, zone;
			float x = 0, z = 0, y = 0;
			bool saved = readSpot(source, spotVariable(spec, item, slot), name, zone, x, z, y);

			if (manage) {
				rows.add(String::valueOf(slot));
				box->addMenuItem("Slot " + String::valueOf(slot) + ": " + (saved ? name + " (" + zone + ")" : String("empty")), slot);
			} else if (saved) {
				rows.add(zone + "|" + String::valueOf(x) + "|" + String::valueOf(z) + "|" + String::valueOf(y) + "|" + name);
				box->addMenuItem(name + " (" + zone + ")", slot);
			}
		}

		if (!manage && rows.isEmpty()) {
			player->sendSystemMessage("No destinations are saved yet. Use Manage Locations to save the spot you stand on.");
			return 0;
		}

		if (manage) {
			box->setPromptTitle("@tcg:manage_locations");
			box->setPromptText("Pick a slot to save the spot you stand on now (outdoors, on a planet). Enter an empty name to clear the slot.");
			box->setCallback(new SuiCallbackImpl(zoneServer, SuiCallbackImpl::PICK_SLOT, rows));
		} else {
			box->setPromptTitle("@tcg:travel_locations");
			box->setPromptText("Where to?");
			box->setCallback(new SuiCallbackImpl(zoneServer, SuiCallbackImpl::PICK_DESTINATION, rows));
		}

		ghost->addSuiBox(box);
		player->sendMessage(box->generateMessage());
		break;
	}
	case FAMILIAR: {
		uint64 playerID = player->getObjectID();
		Reference<FamiliarTask*> current = FamiliarTask::find(playerID);
		String templ = "solo_familiar_" + String(spec->key);

		if (current != nullptr) {
			bool same = current->getTemplate() == templ;
			current->dismiss(playerID);

			if (same) {
				player->sendSystemMessage("You dismiss your familiar.");
				break;
			}
		}

		Reference<FamiliarTask*> task = new FamiliarTask(player, templ);

		{
			Locker locker(&FamiliarTask::registryMutex());
			FamiliarTask::registry().put(playerID, task);
		}

		player->sendSystemMessage("Your familiar comes to your side. Use the deed again to dismiss it.");
		task->execute(); // spawns on its first run, outside the player's lock
		break;
	}
	}

	return 0;
}

inline void awardNextSkillShare(CreatureObject* player, SceneObject* item, const Spec* spec, const String& skillName) {
	Vector<String> skills = nextSkills(player, spec->value);

	if (!skills.contains(skillName))
		return;

	Skill* skill = SkillManager::instance()->getSkill(skillName);

	if (skill == nullptr)
		return;

	const int amount = nextSkillShare(skill, spec->value);
	PlayerObject* ghost = player->getPlayerObject();
	PlayerManager* playerManager = player->getZoneServer()->getPlayerManager();
	if (amount <= 0 || ghost == nullptr || ghost->hasCappedExperience(skill->getXpType()) ||
			playerManager->awardExperience(player, skill->getXpType(), amount, true, 1.0f, false) <= 0) {
		player->sendSystemMessage("No experience was added. You keep the item.");
		return;
	}

	consume(item);
}

inline void SuiCallbackImpl::run(CreatureObject* player, SuiBox* sui, uint32 eventIndex, Vector<UnicodeString>* args) {
	if (eventIndex == 1 || player == nullptr || args->size() < 1)
		return;

	ManagedReference<SceneObject*> item = sui->getUsingObject().get();

	if (item == nullptr)
		return;

	const Spec* spec = findSpec(item->getServerObjectCRC());

	if (spec == nullptr)
		return;

	Locker locker(item, player);
	String text = args->get(0).toString();

	if (mode == NAME_SPOT) {
		if (!item->isASubChildOf(player))
			return;

		PlayerObject* ghost = player->getPlayerObject();
		String variable = spotVariable(spec, item, slot);
		// keep the "|" separator out of the name with a plain filter: replaceAll("|", "") never returned on the live server (12-12)
		StringBuffer clean;

		for (int i = 0; i < text.length(); ++i) {
			if (text.charAt(i) != '|')
				clean << text.charAt(i);
		}

		text = clean.toString();

		if (text.isEmpty()) {
			ghost->setScreenPlayData(ITV_DATA, variable, "");
			player->sendSystemMessage("Slot " + String::valueOf(slot) + " cleared.");
			return;
		}

		Zone* zone = player->getZone();

		if (zone == nullptr || zone->isSpaceZone() || player->getParentID() != 0) {
			player->sendSystemMessage("@tcg:invalid_location_for_location_itv");
			return;
		}

		if (text.length() > 40)
			text = text.subString(0, 40);

		ghost->setScreenPlayData(ITV_DATA, variable, text + "|" + zone->getZoneName() + "|" + String::valueOf(player->getPositionX()) + "|" +
				String::valueOf(player->getPositionZ()) + "|" + String::valueOf(player->getPositionY()));
		player->sendSystemMessage("@tcg:valid_location_set");
		return;
	}

	if (!sui->isListBox())
		return;

	SuiListBox* list = cast<SuiListBox*>(sui);
	int index = Integer::valueOf(text);

	if (index < 0 || index >= list->getMenuSize() || index >= rows.size())
		return;

	if (mode == PICK_SKILL) {
		if (item->isASubChildOf(player))
			awardNextSkillShare(player, item, spec, rows.get(index));
	} else if (mode == PICK_DESTINATION) {
		StringTokenizer tok(rows.get(index));
		tok.setDelimeter("|");
		String zoneName, label;
		tok.getStringToken(zoneName);
		float x = tok.getFloatToken();
		float z = tok.getFloatToken();
		float y = tok.getFloatToken();
		tok.finalToken(label);
		locker.release();
		travel(player, zoneName, x, z, y, label);
	} else if (mode == PICK_SLOT) {
		int chosen = Integer::valueOf(rows.get(index));
		ManagedReference<SuiInputBox*> input = new SuiInputBox(player, SuiWindowType::NONE);
		input->setPromptTitle("@tcg:title_itv_location_set");
		input->setPromptText("@tcg:prompt_itv_location_set");
		input->setUsingObject(item);
		input->setCancelButton(true, "@cancel");
		input->setMaxInputSize(40);
		Vector<String> none;
		input->setCallback(new SuiCallbackImpl(server, NAME_SPOT, none, chosen));
		player->getPlayerObject()->addSuiBox(input);
		player->sendMessage(input->generateMessage());
	}
}

} // namespace SoloTcg

class SoloTcgItemMenuComponent : public TangibleObjectMenuComponent {
public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
		TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

		const SoloTcg::Spec* spec = SoloTcg::findSpec(sceneObject->getServerObjectCRC());

		if (spec == nullptr)
			return;

		bool inInventory = sceneObject->isASubChildOf(player);

		if (spec->kind == SoloTcg::ITV_HOUSE) {
			if (inInventory)
				menuResponse->addRadialMenuItem(21, 3, "@tcg:location_itv_manage_t"); // Manage Locations
			else
				menuResponse->addRadialMenuItem(20, 3, "@tcg:travel_locations"); // View Travel Locations

			return;
		}

		if (!inInventory)
			return;

		menuResponse->addRadialMenuItem(20, 3, "@ui_radial:item_use");

		if (spec->kind == SoloTcg::ITV_SPOTS)
			menuResponse->addRadialMenuItem(21, 3, "@tcg:location_itv_manage_t");
	}

	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
		if (selectedID != 20 && selectedID != 21)
			return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

		if (player == nullptr || !player->isPlayerCreature())
			return 0;

		const SoloTcg::Spec* spec = SoloTcg::findSpec(sceneObject->getServerObjectCRC());

		if (spec == nullptr)
			return 0;

		bool inInventory = sceneObject->isASubChildOf(player);

		if (spec->kind == SoloTcg::ITV_HOUSE) {
			if (!inInventory && !sceneObject->isInRange(player, 8.f)) {
				player->sendSystemMessage("@tcg:itv_out_of_range");
				return 0;
			}
		} else if (!inInventory) {
			return 0;
		}

		return SoloTcg::useItem(sceneObject, player, spec, selectedID);
	}
};

#endif /* SOLOTCGITEMMENUCOMPONENT_H_ */
