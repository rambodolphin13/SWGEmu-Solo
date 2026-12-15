-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: must_tulrus (level 80) x 85/80.
must_tulrus_magma_drenched = Creature:new {
	customName = "a magma-drenched tulrus",
	socialGroup = "must_tulrus_magma_drenched",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 85,
	chanceHit = 0.75,
	damageMin = 610,
	damageMax = 900,
	baseXp = 8150,
	baseHAM = 13810,
	baseHAMmax = 17000,
	armor = 1,
	resists = {30,160,30,180,180,180,30,30,-1},
	meatType = "meat_herbivore",
	meatAmount = 300,
	hideType = "hide_leathery",
	hideAmount = 250,
	boneType = "bone_mammal",
	boneAmount = 200,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/som/tulrus_magma_drenched.iff"},
	hues = { 12, 13, 14, 15 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000
		},
		{
			groups = {
				{group = "som_trophy_tulrus", chance = 10000000}
			},
			lootChance = 200000 -- Solo (goal 7, nge_som_decor)
		}
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"knockdownattack",""},{"dizzyattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(must_tulrus_magma_drenched, "must_tulrus_magma_drenched")
