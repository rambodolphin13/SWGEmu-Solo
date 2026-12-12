-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: stock huurton_huntress (level 28).
kash_jyykle_vulture = Creature:new {
	customName = "a jyykle vulture",
	socialGroup = "kash_jyykle_vulture",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 28,
	chanceHit = 0.37,
	damageMin = 270,
	damageMax = 280,
	baseXp = 2914,
	baseHAM = 8200,
	baseHAMmax = 10000,
	armor = 0,
	resists = {15,15,15,140,200,-1,-1,-1,-1},
	meatType = "meat_avian",
	meatAmount = 15,
	hideType = "hide_wooly",
	hideAmount = 15,
	boneType = "bone_mammal",
	boneAmount = 15,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/ep3_jyykle_vulture.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_jyykle_vulture_nge_parts", chance = 10000000}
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
	primaryAttacks = { {"intimidationattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_jyykle_vulture, "kash_jyykle_vulture")
