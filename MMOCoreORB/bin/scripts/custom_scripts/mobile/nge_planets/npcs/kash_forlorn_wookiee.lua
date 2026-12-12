-- Solo (goal 7, nge_kashyyyk_npcs): written by DevKit/mods/nge_kashyyyk_npcs/tools/npcs.py. Combat numbers: stock dune_stalker_enforcer (level 22).
kash_forlorn_wookiee = Creature:new {
	customName = "a forlorn Wookiee",
	socialGroup = "kash_outcast_wookiee",
	faction = "",
	mobType = MOB_NPC,
	level = 22,
	chanceHit = 0.34,
	damageMin = 200,
	damageMax = 210,
	baseXp = 2006,
	baseHAM = 5400,
	baseHAMmax = 6600,
	armor = 0,
	resists = {20,25,10,10,-1,-1,10,-1,-1},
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

	templates = {"object/mobile/ep3/ep3_forlorn_wookiee_01.iff","object/mobile/ep3/ep3_forlorn_wookiee_02.iff","object/mobile/ep3/ep3_forlorn_wookiee_03.iff","object/mobile/ep3/ep3_forlorn_wookiee_04.iff"},
	lootGroups = {
		{
			groups = {
				{group = "junk", chance = 7000000},
				{group = "wearables_common", chance = 2000000},
				{group = "kashyyyk_relics", chance = 1000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	reactionStf = "@npc_reaction/slang",
	
	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = brawlermaster,
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_forlorn_wookiee, "kash_forlorn_wookiee")
