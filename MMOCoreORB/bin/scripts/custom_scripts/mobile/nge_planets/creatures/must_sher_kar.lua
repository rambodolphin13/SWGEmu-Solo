-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_jundak (level 85) x 100/85, HAM x3, XP x3, damage x1.3.
must_sher_kar = Creature:new {
	customName = "Sher Kar",
	socialGroup = "must_sher_kar",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 100,
	chanceHit = 0.75,
	damageMin = 860,
	damageMax = 1250,
	baseXp = 28590,
	baseHAM = 49410,
	baseHAMmax = 60000,
	armor = 1,
	resists = {160,160,30,180,-1,180,30,30,-1},
	meatType = "meat_carnivore",
	meatAmount = 150,
	hideType = "hide_leathery",
	hideAmount = 120,
	boneType = "bone_mammal",
	boneAmount = 100,
	milk = 0,
	ferocity = 8,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/som/sher_kar.iff"},
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_all", chance = 10000000}
			},
			lootChance = 5000000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"creatureareacombo",""},{"knockdownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_sher_kar, "must_sher_kar")
