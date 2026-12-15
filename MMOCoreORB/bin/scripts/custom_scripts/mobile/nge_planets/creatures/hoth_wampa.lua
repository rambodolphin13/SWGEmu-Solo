-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock endor/mantigrue_hunter (level 38), HAM and XP x1.3, damage x1.1.
hoth_wampa = Creature:new {
	customName = "a wampa",
	socialGroup = "hoth_wampa",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 38,
	chanceHit = 0.41,
	damageMin = 350,
	damageMax = 390,
	baseXp = 4850,
	baseHAM = 11440,
	baseHAMmax = 14040,
	armor = 0,
	resists = {140,140,25,-1,180,-1,180,180,-1},
	meatType = "meat_carnivore",
	meatAmount = 85,
	hideType = "hide_wooly",
	hideAmount = 65,
	boneType = "bone_avian",
	boneAmount = 45,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/wampa.iff"},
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

CreatureTemplates:addCreatureTemplate(hoth_wampa, "hoth_wampa")
