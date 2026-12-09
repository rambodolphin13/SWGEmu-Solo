-- Solo: the Galactic Guide droid in the starting cities' starports (custom_scripts/guide/guide.lua).
galactic_guide = Creature:new {
	customName = "Galactic Guide",
	mobType = MOB_NPC,
	socialGroup = "",
	faction = "",
	level = 1,
	chanceHit = 0.25,
	damageMin = 1,
	damageMax = 1,
	baseXp = 0,
	baseHAM = 1000,
	baseHAMmax = 1000,
	armor = 0,
	resists = {0,0,0,0,0,0,0,0,0},
	meatType = "",
	meatAmount = 0,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = NONE,
	creatureBitmask = NONE,
	optionsBitmask = CONVERSABLE + INVULNERABLE,
	diet = HERBIVORE,

	templates = {"object/mobile/3po_protocol_droid_silver.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "galacticGuideConvoTemplate",
	attacks = {}
}

CreatureTemplates:addCreatureTemplate(galactic_guide, "galactic_guide")
