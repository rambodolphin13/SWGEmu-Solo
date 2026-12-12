-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
kash_mouf = Creature:new {
	customName = "a mouf",
	socialGroup = "kash_mouf",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 30,
	chanceHit = 0.37,
	damageMin = 270,
	damageMax = 280,
	baseXp = 3005,
	baseHAM = 8200,
	baseHAMmax = 10000,
	armor = 0,
	resists = {30,30,15,15,15,15,15,-1,-1},
	meatType = "meat_carnivore",
	meatAmount = 40,
	hideType = "hide_bristley",
	hideAmount = 30,
	boneType = "bone_mammal",
	boneAmount = 25,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/mouf.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_mouf_nge_parts", chance = 10000000}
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
	primaryAttacks = { {"intimidationattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_mouf, "kash_mouf")
