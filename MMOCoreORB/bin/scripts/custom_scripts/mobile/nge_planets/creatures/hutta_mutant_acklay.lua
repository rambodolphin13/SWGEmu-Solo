-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock dathomir/giant_baz_nitch (level 35), HAM and XP x3, damage x1.3.
hutta_mutant_acklay = Creature:new {
	customName = "a mutant acklay",
	socialGroup = "hutta_mutant_acklay",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 35,
	chanceHit = 0.41,
	damageMin = 420,
	damageMax = 460,
	baseXp = 10650,
	baseHAM = 26100,
	baseHAMmax = 32100,
	armor = 0,
	resists = {145,145,25,-1,-1,-1,25,-1,-1},
	meatType = "meat_wild",
	meatAmount = 9,
	hideType = "hide_leathery",
	hideAmount = 5,
	boneType = "bone_mammal",
	boneAmount = 5,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/mutant_acklay.iff"},
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"knockdownattack",""},{"intimidationattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_mutant_acklay, "hutta_mutant_acklay")
