-- Solo (goal 7): Wookiee bartender (custom_scripts/screenplays/planets/nge_planets_towns.lua). Stock templates.
kachirho_bartender = Creature:new {
	customName = "a Wookiee bartender",
	socialGroup = "townsperson",
	faction = "townsperson",
	mobType = MOB_NPC,
	level = 10,
	chanceHit = 0.3,
	damageMin = 50,
	damageMax = 60,
	baseXp = 0,
	baseHAM = 1000,
	baseHAMmax = 1200,
	armor = 0,
	resists = {0,0,0,0,0,0,0,0,-1},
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
	optionsBitmask = AIENABLED + INVULNERABLE + CONVERSABLE,
	diet = HERBIVORE,

	templates = {"object/mobile/wookiee_male.iff", "object/mobile/wookiee_female.iff"},
	lootGroups = {},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "BartendersConversationTemplate",
	primaryAttacks = {},
	secondaryAttacks = {}
}

CreatureTemplates:addCreatureTemplate(kachirho_bartender, "kachirho_bartender")
