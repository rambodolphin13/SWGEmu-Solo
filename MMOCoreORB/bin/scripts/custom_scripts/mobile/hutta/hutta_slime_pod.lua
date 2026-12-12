-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/hutta/hutta_slime_pod.lua); changes: appearance hutta_slime_pod.iff (not in our client) -> gnort_hue.iff.

hutta_slime_pod = Creature:new {
	scale = 0.75,
	objectName = "",
	customName = "a slime pod",
	socialGroup = "hutta_slime_pod",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 6,
	chanceHit = 0.25,
	damageMin = 50,
	damageMax = 55,
	baseXp = 113,
	baseHAM = 180,
	baseHAMmax = 220,
	armor = 0,
	resists = {0,0,0,0,0,0,0,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 5,
	hideType = "hide_leathery",
	hideAmount = 3,
	boneType = "bone_mammal",
	boneAmount = 2,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/gnort_hue.iff"},
	hues = { 0, 1, 2, 3, 4, 5, 6, 7 },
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

CreatureTemplates:addCreatureTemplate(hutta_slime_pod, "hutta_slime_pod")
