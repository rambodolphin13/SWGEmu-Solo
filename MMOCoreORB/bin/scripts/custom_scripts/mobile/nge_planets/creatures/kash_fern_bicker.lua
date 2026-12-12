-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: stock young_malkloc (level 20).
kash_fern_bicker = Creature:new {
	customName = "a fern bicker",
	socialGroup = "kash_fern_bicker",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 20,
	chanceHit = 0.32,
	damageMin = 160,
	damageMax = 170,
	baseXp = 1609,
	baseHAM = 5000,
	baseHAMmax = 6100,
	armor = 0,
	resists = {125,125,5,5,-1,-1,-1,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 850,
	hideType = "hide_leathery",
	hideAmount = 900,
	boneType = "bone_mammal",
	boneAmount = 850,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/ep3_fern_bicker.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_fern_bicker_nge_parts", chance = 10000000}
			},
			lootChance = 1500000
		},
		{
			groups = {
				{group = "kashyyyk_relics", chance = 10000000}
			},
			lootChance = 500000
		},
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_fern_bicker, "kash_fern_bicker")
