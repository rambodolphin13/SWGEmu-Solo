-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: stock boar_wolf (level 25).
kash_roroo = Creature:new {
	customName = "a ro-roo",
	socialGroup = "kash_roroo",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 25,
	chanceHit = 0.36,
	damageMin = 240,
	damageMax = 250,
	baseXp = 2543,
	baseHAM = 8100,
	baseHAMmax = 9900,
	armor = 0,
	resists = {150,-1,130,-1,130,130,-1,-1,-1},
	meatType = "meat_carnivore",
	meatAmount = 65,
	hideType = "hide_leathery",
	hideAmount = 40,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/ep3_roroo.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_roroo_nge_parts", chance = 10000000}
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
	primaryAttacks = { {"dizzyattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_roroo, "kash_roroo")
