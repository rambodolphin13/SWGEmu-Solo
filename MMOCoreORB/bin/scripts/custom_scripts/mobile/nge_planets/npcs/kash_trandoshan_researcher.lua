-- Solo (goal 7, nge_kashyyyk_npcs): written by DevKit/mods/nge_kashyyyk_npcs/tools/npcs.py. Combat numbers: stock jinda_outcast (level 30).
kash_trandoshan_researcher = Creature:new {
	customName = "a Trandoshan researcher",
	mobType = MOB_NPC,
	socialGroup = "kash_trandoshan",
	faction = "",
	level = 30,
	chanceHit = 0.39,
	damageMin = 310,
	damageMax = 330,
	baseXp = 3005,
	baseHAM = 8100,
	baseHAMmax = 9900,
	armor = 0,
	resists = {0,0,0,0,0,0,0,0,-1},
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

	templates = {"object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_01.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_02.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_03.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_04.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_05.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_06.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_07.iff","object/mobile/ep3/ep3_clone_relics_trandoshan_researcher_08.iff"},
	lootGroups = {
		{
			groups = {
				{group = "junk", chance = 6000000},
				{group = "pistols", chance = 1000000},
				{group = "carbines", chance = 1000000},
				{group = "wearables_common", chance = 1000000},
				{group = "kashyyyk_relics", chance = 1000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "pirate_weapons_light",
	secondaryWeapon = "unarmed",
	conversationTemplate = "",
	
	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(marksmanmaster,pistoleermaster),
	secondaryAttacks = brawlermaster
}

CreatureTemplates:addCreatureTemplate(kash_trandoshan_researcher, "kash_trandoshan_researcher")
