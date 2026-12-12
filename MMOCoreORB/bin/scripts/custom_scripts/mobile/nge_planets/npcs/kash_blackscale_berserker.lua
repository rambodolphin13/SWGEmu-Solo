-- Solo (goal 7, nge_kashyyyk_npcs): written by DevKit/mods/nge_kashyyyk_npcs/tools/npcs.py. Combat numbers: stock jinda_veteran (level 45).
kash_blackscale_berserker = Creature:new {
	customName = "a Blackscale Wookiee berserker",
	mobType = MOB_NPC,
	socialGroup = "kash_blackscale",
	faction = "",
	level = 45,
	chanceHit = 0.47,
	damageMin = 370,
	damageMax = 450,
	baseXp = 4461,
	baseHAM = 9700,
	baseHAMmax = 11900,
	armor = 1,
	resists = {30,30,30,30,30,30,30,30,-1},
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

	templates = {"object/mobile/ep3/ep3_blackscale_wookiee_berserker_01.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_02.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_03.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_04.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_05.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_06.iff","object/mobile/ep3/ep3_blackscale_wookiee_berserker_07.iff"},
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
	primaryWeapon = "melee_weapons",
	secondaryWeapon = "unarmed",
	conversationTemplate = "",
	
	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(brawlermaster,fencermaster,swordsmanmaster,pikemanmaster),
	secondaryAttacks = brawlermaster
}

CreatureTemplates:addCreatureTemplate(kash_blackscale_berserker, "kash_blackscale_berserker")
