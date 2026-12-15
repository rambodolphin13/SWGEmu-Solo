-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock corellia/dalyrake (level 9).
hutta_whuffa_worm = Creature:new {
	customName = "a whuffa worm",
	socialGroup = "hutta_whuffa_worm",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 9,
	chanceHit = 0.27,
	damageMin = 80,
	damageMax = 90,
	baseXp = 290,
	baseHAM = 680,
	baseHAMmax = 820,
	armor = 0,
	resists = {0,0,0,0,0,0,0,-1,-1},
	meatType = "meat_insect",
	meatAmount = 25,
	hideType = "hide_scaley",
	hideAmount = 45,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/whuffa_worm.iff"},
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_whuffa_worm, "hutta_whuffa_worm")
