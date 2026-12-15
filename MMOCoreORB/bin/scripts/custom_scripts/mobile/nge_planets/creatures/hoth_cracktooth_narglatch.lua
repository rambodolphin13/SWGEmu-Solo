-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock dantooine/voritor_dasher (level 30).
hoth_cracktooth_narglatch = Creature:new {
	customName = "a cracktooth narglatch",
	socialGroup = "hoth_cracktooth_narglatch",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 30,
	chanceHit = 0.39,
	damageMin = 340,
	damageMax = 400,
	baseXp = 3000,
	baseHAM = 9300,
	baseHAMmax = 11300,
	armor = 0,
	resists = {20,-1,20,-1,-1,-1,-1,20,-1},
	meatType = "meat_carnivore",
	meatAmount = 40,
	hideType = "hide_leathery",
	hideAmount = 30,
	boneType = "bone_avian",
	boneAmount = 35,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/warren_cracktooth.iff"},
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
	primaryAttacks = { {"posturedownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hoth_cracktooth_narglatch, "hoth_cracktooth_narglatch")
