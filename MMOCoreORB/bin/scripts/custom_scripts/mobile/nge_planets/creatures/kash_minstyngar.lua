-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
kash_minstyngar = Creature:new {
	customName = "a minstyngar",
	socialGroup = "kash_minstyngar",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 35,
	chanceHit = 0.41,
	damageMin = 315,
	damageMax = 340,
	baseXp = 3279,
	baseHAM = 8700,
	baseHAMmax = 10700,
	armor = 0,
	resists = {30,30,30,-1,30,30,30,-1,-1},
	meatType = "meat_carnivore",
	meatAmount = 40,
	hideType = "hide_wooly",
	hideAmount = 35,
	boneType = "bone_mammal",
	boneAmount = 30,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/minstyngar.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_minstyngar_nge_parts", chance = 10000000}
			},
			lootChance = 1500000 -- Solo (goal 7, nge_creature_loot)
		},
		{
			groups = {
				{group = "kashyyyk_relics", chance = 10000000}
			},
			lootChance = 500000 -- Solo (goal 7, nge_creature_loot)
		},
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_minstyngar, "kash_minstyngar")
