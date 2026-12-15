-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock endor/bark_mite_burrower_swarmling (level 20).
hutta_bane_back_spider = Creature:new {
	customName = "a bane-back spider",
	socialGroup = "hutta_bane_back_spider",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 20,
	chanceHit = 0.32,
	damageMin = 210,
	damageMax = 220,
	baseXp = 1610,
	baseHAM = 3500,
	baseHAMmax = 4300,
	armor = 0,
	resists = {5,120,-1,135,-1,120,135,-1,-1},
	meatType = "meat_insect",
	meatAmount = 50,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/bane_back_spider.iff"},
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
	primaryAttacks = { {"mediumpoison",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_bane_back_spider, "hutta_bane_back_spider")
