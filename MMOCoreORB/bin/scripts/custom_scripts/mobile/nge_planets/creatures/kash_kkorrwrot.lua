-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
kash_kkorrwrot = Creature:new {
	customName = "a kkorrwrot",
	socialGroup = "kash_kkorrwrot",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 40,
	chanceHit = 0.47,
	damageMin = 345,
	damageMax = 400,
	baseXp = 4006,
	baseHAM = 9300,
	baseHAMmax = 11300,
	armor = 0,
	resists = {40,40,20,20,-1,20,20,-1,-1},
	meatType = "meat_insect",
	meatAmount = 30,
	hideType = "hide_scaley",
	hideAmount = 40,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/kkorrwrot.iff"},
	lootGroups = {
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
	primaryAttacks = { {"strongpoison",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_kkorrwrot, "kash_kkorrwrot")
