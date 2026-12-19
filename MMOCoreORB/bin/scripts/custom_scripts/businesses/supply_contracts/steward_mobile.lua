-- Loaded by the mobile template registry.
local steward = Creature:new {
	customName = "Cantina kitchen steward",
	mobType = MOB_NPC,
	level = 1,
	chanceHit = 0.24,
	damageMin = 1,
	damageMax = 1,
	baseHAM = 1000,
	baseHAMmax = 1000,
	pvpBitmask = NONE,
	creatureBitmask = NONE,
	optionsBitmask = CONVERSABLE + INVULNERABLE,
	templates = { "object/mobile/3po_protocol_droid_silver.iff" },
	conversationTemplate = "supplyStewardConversation",
}

CreatureTemplates:addCreatureTemplate(steward, "supply_contract_steward")
