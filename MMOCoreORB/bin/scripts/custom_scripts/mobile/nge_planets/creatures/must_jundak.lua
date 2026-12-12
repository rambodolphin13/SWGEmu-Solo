-- Solo (goal 7): Kashyyyk/Mustafar wildlife. docs/planets/KASHYYYK.md, MUSTAFAR.md.
-- Client templates and art: MTG (harvested into DevKit/mods/kashyyyk, mustafar). Combat numbers: ours, taken from
-- stock pre-CU creatures of the same level; names and roles follow SOE's creatures.tab as listed in Stardust 3.
must_jundak = Creature:new {
	customName = "a jundak",
	socialGroup = "must_jundak",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 85,
	chanceHit = 0.75,
	damageMin = 560,
	damageMax = 820,
	baseXp = 8100,
	baseHAM = 14000,
	baseHAMmax = 17000,
	armor = 1,
	resists = {160,160,30,180,-1,180,30,30,-1},
	meatType = "meat_carnivore",
	meatAmount = 150,
	hideType = "hide_leathery",
	hideAmount = 120,
	boneType = "bone_mammal",
	boneAmount = 100,
	milk = 0,
	tamingChance = 0,
	ferocity = 8,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/jundak.iff"},
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000 -- Solo (goal 7, nge_creature_loot)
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

CreatureTemplates:addCreatureTemplate(must_jundak, "must_jundak")
