-- Solo (goal 7, nge_planet_npcs): written by DevKit/mods/nge_planet_npcs/tools/npcs.py. Combat numbers: stock imperial_probe_drone (level 14) x 22/14.
hoth_probe_droid = Creature:new {
	customName = "an Imperial probe droid",
	socialGroup = "imperial",
	faction = "imperial",
	mobType = MOB_DROID,
	level = 22,
	chanceHit = 0.31,
	damageMin = 240,
	damageMax = 250,
	baseXp = 1120,
	baseHAM = 2260,
	baseHAMmax = 2640,
	armor = 0,
	resists = {0,0,0,0,0,0,0,-1,-1},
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
	creatureBitmask = PACK,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/probot.iff"},
	lootGroups = {},
	conversationTemplate = "",

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "object/weapon/ranged/droid/droid_probot_ranged.iff",
	secondaryWeapon = "object/weapon/ranged/droid/droid_probot_ranged.iff",
	defaultAttack = "attack",
}

CreatureTemplates:addCreatureTemplate(hoth_probe_droid, "hoth_probe_droid")
