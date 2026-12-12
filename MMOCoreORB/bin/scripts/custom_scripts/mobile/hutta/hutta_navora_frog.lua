-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/hutta/hutta_navora_frog.lua); changes: none.

hutta_navora_frog = Creature:new {
	objectName = "",
	customName = "a navora frog",
	socialGroup = "hutta_navora_frog",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 5,
	chanceHit = 0.25,
	damageMin = 45,
	damageMax = 50,
	baseXp = 85,
	baseHAM = 135,
	baseHAMmax = 165,
	armor = 0,
	resists = {0,0,0,0,0,0,0,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 5,
	hideType = "hide_leathery",
	hideAmount = 3,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/chuba_hue.iff"},
	controlDeviceTemplate = "object/intangible/pet/chuba_hue.iff",
	hues = { 24, 25, 26, 27, 28, 29, 30, 31 },
	lootGroups = {
		{
			groups = {
				{group = "nge_creature_parts", chance = 10000000}
			},
			lootChance = 1000000 -- Solo (goal 7, nge_creature_loot)
		},
	},

	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	
	primaryAttacks = {},
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_navora_frog, "hutta_navora_frog")
