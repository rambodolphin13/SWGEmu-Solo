-- Solo (goal 7, nge_creatures3): written by DevKit/mods/nge_creatures3/tools/creatures.py. Combat numbers: stock corellia/corellian_butterfly_defender (level 18).
hutta_scorpion_kliknik = Creature:new {
	customName = "a scorpion kliknik",
	socialGroup = "hutta_scorpion_kliknik",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 18,
	chanceHit = 0.32,
	damageMin = 210,
	damageMax = 220,
	baseXp = 1260,
	baseHAM = 2000,
	baseHAMmax = 2400,
	armor = 0,
	resists = {5,115,-1,-1,-1,-1,-1,-1,-1},
	meatType = "meat_insect",
	meatAmount = 16,
	hideType = "hide_scaley",
	hideAmount = 16,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + HERD,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/scorpion_kliknik.iff"},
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
	primaryAttacks = { {"mildpoison",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_scorpion_kliknik, "hutta_scorpion_kliknik")
