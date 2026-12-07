-- Solo: account companions.
-- The stand-in NPC another character on your account uses when you call it from your datapad.
-- Looks, gear, level and HAM are copied from that character on every call (see
-- AccountCompanionManager); the numbers here are only the starting point and the
-- unarmed damage at level 10, which scales with the character's level.
account_companion = Creature:new {
	objectName = "",
	customName = "Companion",
	socialGroup = "",
	faction = "",
	mobType = MOB_NPC,
	level = 10,
	chanceHit = 0.4,
	damageMin = 90,
	damageMax = 110,
	baseXp = 0,
	baseHAM = 1000,
	baseHAMmax = 1000,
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
	pvpBitmask = ATTACKABLE,
	creatureBitmask = NONE,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/account_companion/human_male.iff"},
	lootGroups = {},

	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",

	primaryAttacks = {},
	secondaryAttacks = {}
}

CreatureTemplates:addCreatureTemplate(account_companion, "account_companion")
