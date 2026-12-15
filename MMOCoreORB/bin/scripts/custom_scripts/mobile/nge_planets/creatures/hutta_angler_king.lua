-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock dathomir/gaping_spider (level 26), HAM and XP x2, damage x1.2.
hutta_angler_king = Creature:new {
	customName = "an angler king",
	socialGroup = "hutta_angler_king",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 26,
	chanceHit = 0.36,
	damageMin = 300,
	damageMax = 310,
	baseXp = 5460,
	baseHAM = 15400,
	baseHAMmax = 18800,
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

	templates = {"object/mobile/angler_king.iff"},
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
	primaryAttacks = { {"mediumpoison",""},{"knockdownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_angler_king, "hutta_angler_king")
