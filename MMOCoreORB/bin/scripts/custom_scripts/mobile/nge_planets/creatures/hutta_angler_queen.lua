-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock dathomir/gaping_spider (level 26) x 28/26, HAM and XP x2, damage x1.2.
hutta_angler_queen = Creature:new {
	customName = "an angler queen",
	socialGroup = "hutta_angler_queen",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 28,
	chanceHit = 0.36,
	damageMin = 320,
	damageMax = 340,
	baseXp = 5880,
	baseHAM = 16580,
	baseHAMmax = 20250,
	armor = 0,
	resists = {130,125,-1,15,-1,15,-1,-1,-1},
	meatType = "meat_insect",
	meatAmount = 8,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 4,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/angler_queen.iff"},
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
	primaryAttacks = { {"mediumpoison",""},{"posturedownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_angler_queen, "hutta_angler_queen")
