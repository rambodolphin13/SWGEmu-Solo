-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_blistmok (level 75) x 80/75.
must_blistmok_trampler = Creature:new {
	customName = "a blistmok trampler",
	socialGroup = "must_blistmok_trampler",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 80,
	chanceHit = 0.7,
	damageMin = 530,
	damageMax = 750,
	baseXp = 7690,
	baseHAM = 12800,
	baseHAMmax = 16000,
	armor = 1,
	resists = {145,160,25,180,180,180,25,25,-1},
	meatType = "meat_reptilian",
	meatAmount = 100,
	hideType = "hide_leathery",
	hideAmount = 90,
	boneType = "bone_avian",
	boneAmount = 70,
	milk = 0,
	ferocity = 8,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/blistmok_trampler.iff"},
	hues = { 32, 33, 34, 35 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_blistmok", chance = 10000000}
			},
			lootChance = 200000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"strongdisease",""},{"creatureareaattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_blistmok_trampler, "must_blistmok_trampler")
