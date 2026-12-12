-- Solo (goal 7, nge_kashyyyk_npcs): written by DevKit/mods/nge_kashyyyk_npcs/tools/npcs.py. Combat numbers: stock seasoned_jinda_warrior (level 35).
kash_feral_wookiee = Creature:new {
	customName = "a feral Rryatt Wookiee",
	mobType = MOB_NPC,
	socialGroup = "kash_feral_wookiee",
	faction = "",
	level = 35,
	chanceHit = 0.41,
	damageMin = 320,
	damageMax = 350,
	baseXp = 3460,
	baseHAM = 8800,
	baseHAMmax = 10800,
	armor = 0,
	resists = {-1,50,-1,50,50,70,50,-1,-1},
	meatType = "",
	meatAmount = 0,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/ep3/ep3_rryatt_feral_wookiee_01.iff","object/mobile/ep3/ep3_rryatt_feral_wookiee_02.iff","object/mobile/ep3/ep3_rryatt_feral_wookiee_03.iff","object/mobile/ep3/ep3_rryatt_feral_wookiee_04.iff"},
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
	primaryWeapon = "primitive_weapons",
	secondaryWeapon = "unarmed",
	conversationTemplate = "",
	
	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(brawlermaster,fencermaster,swordsmanmaster),
	secondaryAttacks = brawlermaster
}

CreatureTemplates:addCreatureTemplate(kash_feral_wookiee, "kash_feral_wookiee")
