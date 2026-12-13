-- Written by swg tre finish (nge_armor); body from MTG armor_mandalorian_imperial_helmet.lua [rearmor.py: stats from stock mandalorian/armor_mandalorian_helmet]

object_tangible_wearables_armor_mandalorian_imperial_armor_mandalorian_imperial_helmet = object_tangible_wearables_armor_mandalorian_imperial_shared_armor_mandalorian_imperial_helmet:new {
	templateType = ARMOROBJECT,
	objectMenuComponent = "ArmorObjectMenuComponent",

	faction = "imperial",
	--noTrade = 1,
	playerRaces = { 	"object/creature/player/smc_female.iff",
				"object/creature/player/smc_male.iff",
				"object/creature/player/nightsister_female.iff",
				"object/creature/player/nightsister_male.iff",
				"object/creature/player/nikto_male.iff",
				"object/creature/player/nikto_female.iff",
				"object/creature/player/aqualish_female.iff",
				"object/creature/player/aqualish_male.iff",
				"object/creature/player/bith_female.iff",
				"object/creature/player/bith_male.iff",
				"object/creature/player/chiss_female.iff",
				"object/creature/player/chiss_male.iff",
				"object/creature/player/bothan_female.iff",
				"object/creature/player/bothan_male.iff",
				"object/creature/player/human_male.iff",
				"object/creature/player/human_female.iff",
				"object/creature/player/moncal_male.iff",
				"object/creature/player/moncal_female.iff",
				"object/creature/player/rodian_male.iff",
				"object/creature/player/rodian_female.iff",
				"object/creature/player/sullustan_male.iff",
				"object/creature/player/sullustan_female.iff",
				"object/creature/player/trandoshan_male.iff",
				"object/creature/player/trandoshan_female.iff",
				"object/creature/player/twilek_male.iff",
				"object/creature/player/twilek_female.iff",
				"object/creature/player/zabrak_male.iff",
				"object/creature/player/zabrak_female.iff" },
	
	-- The damage types in WeaponObject
	vulnerability = COLD + ELECTRICITY + STUN + LIGHTSABER,
	-- These are default Blue Frog stats
	healthEncumbrance = 45,
	actionEncumbrance = 48,
	mindEncumbrance = 286,
	maxCondition = 40000,
	-- LIGHT, MEDIUM, HEAVY
	rating = LIGHT,
	kinetic = 58,
	energy = 58,
	electricity = 0,
	stun = 0,
	blast = 65,
	heat = 58,
	cold = 0,
	acid = 58,
	lightSaber = 0,
	skillMods = {
        {"slope_move", 2},
        {"dizzy_defense", 2},
        {"melee_defense", 2},
        {"ranged_defense", 2}
    }
}

ObjectTemplates:addTemplate(object_tangible_wearables_armor_mandalorian_imperial_armor_mandalorian_imperial_helmet, "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_helmet.iff")
