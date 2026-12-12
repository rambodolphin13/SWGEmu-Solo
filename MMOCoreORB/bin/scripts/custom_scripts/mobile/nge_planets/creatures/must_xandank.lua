-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
must_xandank = Creature:new {
	customName = "a xandank",
	socialGroup = "must_xandank",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 70,
	chanceHit = 0.65,
	damageMin = 510,
	damageMax = 730,
	baseXp = 6747,
	baseHAM = 11000,
	baseHAMmax = 14000,
	armor = 1,
	resists = {160,160,160,150,20,20,20,20,-1},
	meatType = "meat_reptilian",
	meatAmount = 90,
	hideType = "hide_scaley",
	hideAmount = 80,
	boneType = "bone_mammal",
	boneAmount = 60,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/xandank.iff"},
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000 -- Solo (goal 7, nge_creature_loot)
		},
		{
			groups = {
				{group = "som_trophy_xandank", chance = 10000000}
			},
			lootChance = 200000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"intimidationattack",""},{"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_xandank, "must_xandank")
