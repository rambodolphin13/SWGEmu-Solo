-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: stock bordok_herd_master (level 40).
kash_varactyl = Creature:new {
	customName = "a varactyl",
	socialGroup = "kash_varactyl",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 40,
	chanceHit = 0.43,
	damageMin = 355,
	damageMax = 420,
	baseXp = 3915,
	baseHAM = 9500,
	baseHAMmax = 11600,
	armor = 0,
	resists = {25,25,25,200,200,-1,-1,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 250,
	hideType = "hide_leathery",
	hideAmount = 175,
	boneType = "bone_mammal",
	boneAmount = 165,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/varactyl.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_varactyl_nge_parts", chance = 10000000}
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
	primaryAttacks = { {"knockdownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_varactyl, "kash_varactyl")
