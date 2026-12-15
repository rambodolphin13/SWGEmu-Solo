-- Solo (goal 7, nge_planet_npcs): written by DevKit/mods/nge_planet_npcs/tools/npcs.py. Combat numbers: stock stormtrooper (level 25) x 30/25.
hoth_snowtrooper = Creature:new {
	customName = "a snowtrooper",
	socialGroup = "imperial",
	mobType = MOB_NPC,
	faction = "imperial",
	level = 30,
	chanceHit = 0.36,
	damageMin = 290,
	damageMax = 300,
	baseXp = 3160,
	baseHAM = 8640,
	baseHAMmax = 10560,
	armor = 0,
	resists = {15,15,40,15,15,15,15,-1,-1},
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
	scale = 1.05,

	outfit = "hoth_snowtrooper_outfit",
	templates = {"object/mobile/human_male.iff"},
	lootGroups = {
		{
			groups = {
				{group = "imperial_stormtrooper_tier_1", chance = 10000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "stormtrooper_carbine",
	secondaryWeapon = "none",
	thrownWeapon = "thrown_weapons",

	conversationTemplate = "",
	reactionStf = "@npc_reaction/stormtrooper",
	personalityStf = "@hireling/hireling_stormtrooper",

	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = carbineermaster,
	secondaryAttacks = {}
}

CreatureTemplates:addCreatureTemplate(hoth_snowtrooper, "hoth_snowtrooper")
