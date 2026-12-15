-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_jundak (level 85) x 88/85.
must_jundak_devourer = Creature:new {
	customName = "a jundak devourer",
	socialGroup = "must_jundak_devourer",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 88,
	chanceHit = 0.75,
	damageMin = 580,
	damageMax = 850,
	baseXp = 8390,
	baseHAM = 14490,
	baseHAMmax = 17600,
	armor = 1,
	resists = {160,160,30,180,-1,180,30,30,-1},
	meatType = "meat_carnivore",
	meatAmount = 150,
	hideType = "hide_leathery",
	hideAmount = 120,
	boneType = "bone_mammal",
	boneAmount = 100,
	milk = 0,
	ferocity = 8,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/jundak_devourer.iff"},
	hues = { 42, 48, 50 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_jundak", chance = 10000000}
			},
			lootChance = 200000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"creatureareacombo",""},{"knockdownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_jundak_devourer, "must_jundak_devourer")
