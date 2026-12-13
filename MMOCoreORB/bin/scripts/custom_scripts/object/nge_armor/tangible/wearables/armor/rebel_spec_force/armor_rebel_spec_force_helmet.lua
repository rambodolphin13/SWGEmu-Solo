-- Written by swg tre finish (nge_armor); body from MTG armor_rebel_spec_force_helmet.lua [rearmor.py: stats from stock marine/armor_marine_helmet]

object_tangible_wearables_armor_rebel_spec_force_armor_rebel_spec_force_helmet = object_tangible_wearables_armor_rebel_spec_force_shared_armor_rebel_spec_force_helmet:new {
	templateType = ARMOROBJECT,

	faction = "Rebel",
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
				"object/creature/player/zabrak_female.iff",
				"object/creature/player/wookiee_male.iff",
				"object/creature/player/wookiee_female.iff",
				"object/creature/player/ithorian_male.iff",
				"object/creature/player/ithorian_female.iff" },
	
	-- The damage types in WeaponObject
	vulnerability = ACID + HEAT + STUN + LIGHTSABER,
	-- These are default Blue Frog stats
	healthEncumbrance = 15,
	actionEncumbrance = 16,
	mindEncumbrance = 225,
	maxCondition = 45000,
	-- LIGHT, MEDIUM, HEAVY
	rating = LIGHT,
	kinetic = 30,
	energy = 30,
	electricity = 30,
	stun = 0,
	blast = 30,
	heat = 0,
	cold = 30,
	acid = 0,
	lightSaber = 0,
	skillMods = {
        {"slope_move", 2},
        {"dizzy_defense", 2},
        {"blind_defense", 2},
        {"stun_defense", 2}
    }
}

ObjectTemplates:addTemplate(object_tangible_wearables_armor_rebel_spec_force_armor_rebel_spec_force_helmet, "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_helmet.iff")
