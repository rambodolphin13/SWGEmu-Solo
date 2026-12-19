-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/hutta/zirta_the_hutt.lua); changes: weapons -> primaryWeapon, attacks -> primaryAttacks.

zirta_the_hutt = Creature:new {
	objectName = "@mob/creature_names:borvo_the_hutt",
	customName = "Zirta Besadii",
	socialGroup = "borvo",
	faction = "borvo",
	mobType = MOB_NPC,
	level = 100,
	chanceHit = 1,
	damageMin = 645,
	damageMax = 1000,
	baseXp = 9336,
	baseHAM = 24000,
	baseHAMmax = 30000,
	armor = 0,
	resists = {0,0,0,0,0,0,0,0,-1},
	meatType = "",
	meatAmount = 0,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 2 * 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = NONE,
	creatureBitmask = NONE,
	optionsBitmask = AIENABLED, -- + CONVERSABLE,
	diet = HERBIVORE,

	templates = {"object/mobile/borvo.iff"},
	lootGroups = {},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = {
	},
	secondaryAttacks = {}
}

CreatureTemplates:addCreatureTemplate(zirta_the_hutt, "zirta_the_hutt")
