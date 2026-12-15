-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_lava_flea (level 60) x 65/60.
must_lava_flea_smoldering = Creature:new {
	customName = "a smoldering lava flea",
	socialGroup = "must_lava_flea_smoldering",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 65,
	chanceHit = 0.55,
	damageMin = 480,
	damageMax = 640,
	baseXp = 6320,
	baseHAM = 11920,
	baseHAMmax = 14080,
	armor = 1,
	resists = {160,150,-1,160,-1,160,160,10,-1},
	meatType = "meat_insect",
	meatAmount = 80,
	hideType = "hide_scaley",
	hideAmount = 60,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 8,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + STALKER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/lava_flea_smoldering.iff"},
	hues = { 60, 61, 62, 63 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_lava_flea", chance = 10000000}
			},
			lootChance = 200000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"creatureareaattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_lava_flea_smoldering, "must_lava_flea_smoldering")
