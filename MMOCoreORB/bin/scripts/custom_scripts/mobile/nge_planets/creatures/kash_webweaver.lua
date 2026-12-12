-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
kash_webweaver = Creature:new {
	customName = "a webweaver",
	socialGroup = "kash_webweaver",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 45,
	chanceHit = 0.45,
	damageMin = 375,
	damageMax = 460,
	baseXp = 4370,
	baseHAM = 10000,
	baseHAMmax = 12000,
	armor = 0,
	resists = {45,30,30,40,40,-1,-1,-1,-1},
	meatType = "meat_insect",
	meatAmount = 20,
	hideType = "hide_scaley",
	hideAmount = 20,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + STALKER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/webweaver.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_webweaver_nge_parts", chance = 10000000}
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
	primaryAttacks = { {"mediumpoison",""},{"posturedownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_webweaver, "kash_webweaver")
