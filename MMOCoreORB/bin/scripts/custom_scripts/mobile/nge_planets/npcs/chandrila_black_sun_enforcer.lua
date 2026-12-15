-- Solo (goal 7, nge_planet_npcs): written by DevKit/mods/nge_planet_npcs/tools/npcs.py. Combat numbers: stock black_sun_minion (level 21) x 22/21.
chandrila_black_sun_enforcer = Creature:new {
	customName = "a Black Sun enforcer",
	mobType = MOB_NPC,
	socialGroup = "chandrila_black_sun",
	faction = "",
	level = 22,
	chanceHit = 0.32,
	damageMin = 200,
	damageMax = 210,
	baseXp = 1890,
	baseHAM = 5660,
	baseHAMmax = 6910,
	armor = 0,
	resists = {125,10,10,10,10,-1,-1,-1,-1},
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
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,
	scale = 1.15,

	templates = {"object/mobile/dressed_black_sun_guard.iff"},
	lootGroups = {
		{
			groups = {
				{group = "thug_tier_1", chance = 10000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "pirate_weapons_heavy",
	secondaryWeapon = "unarmed",
	conversationTemplate = "",
	
	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(bountyhuntermid,marksmanmaster,brawlermaster),
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(chandrila_black_sun_enforcer, "chandrila_black_sun_enforcer")
