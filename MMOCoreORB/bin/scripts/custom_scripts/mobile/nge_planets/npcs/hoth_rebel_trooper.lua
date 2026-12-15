-- Solo (goal 7, nge_planet_npcs): written by DevKit/mods/nge_planet_npcs/tools/npcs.py. Combat numbers: stock rebel_commando (level 25) x 28/25.
hoth_rebel_trooper = Creature:new {
	customName = "a Rebel Hoth trooper",
	mobType = MOB_NPC,
	socialGroup = "rebel",
	faction = "rebel",
	level = 28,
	chanceHit = 0.36,
	damageMin = 270,
	damageMax = 280,
	baseXp = 2950,
	baseHAM = 8060,
	baseHAMmax = 9860,
	armor = 0,
	resists = {0,0,40,0,0,0,0,-1,-1},
	meatType = "",
	meatAmount = 0,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/dressed_rebel_snow_echo_base_m_01.iff","object/mobile/dressed_rebel_snow_echo_base_m_02.iff","object/mobile/dressed_rebel_snow_echo_base_m_03.iff","object/mobile/dressed_rebel_snow_echo_base_m_04.iff","object/mobile/dressed_rebel_snow_echo_base_f_01.iff","object/mobile/dressed_rebel_snow_echo_base_f_02.iff","object/mobile/dressed_rebel_snow_echo_base_f_03.iff","object/mobile/dressed_rebel_snow_echo_base_f_04.iff"},
	lootGroups = {
		{
			groups = {
				{group = "rebel_commando_tier_1", chance = 10000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "rebel_carbine",
	secondaryWeapon = "commando_melee",
	thrownWeapon = "thrown_weapons",

	conversationTemplate = "",
	reactionStf = "@npc_reaction/military",
	personalityStf = "@hireling/hireling_military",

	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(carbineernovice,marksmanmaster),
	secondaryAttacks = merge(tkanovice,brawlermaster)
}

CreatureTemplates:addCreatureTemplate(hoth_rebel_trooper, "hoth_rebel_trooper")
