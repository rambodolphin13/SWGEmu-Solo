-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_xandank (level 70) x 90/70, HAM x1.5, XP x1.5, damage x1.1.
must_xandank_patriarch = Creature:new {
	customName = "a xandank patriarch",
	socialGroup = "must_xandank_patriarch",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 90,
	chanceHit = 0.65,
	damageMin = 720,
	damageMax = 1030,
	baseXp = 13010,
	baseHAM = 21210,
	baseHAMmax = 27000,
	armor = 1,
	resists = {160,160,160,150,20,20,20,20,-1},
	meatType = "meat_reptilian",
	meatAmount = 90,
	hideType = "hide_scaley",
	hideAmount = 80,
	boneType = "bone_mammal",
	boneAmount = 60,
	milk = 0,
	ferocity = 8,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/xandank_patriarch.iff"},
	hues = { 1, 2, 3, 4, 5, 6, 7 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_xandank", chance = 10000000}
			},
			lootChance = 2500000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"intimidationattack",""},{"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_xandank_patriarch, "must_xandank_patriarch")
