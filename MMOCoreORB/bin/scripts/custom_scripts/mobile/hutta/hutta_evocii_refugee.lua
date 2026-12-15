-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/hutta/hutta_evocii_refugee.lua); changes: NGE Myyydril refugee looks (nge_npc_looks, Claude 2026-12-15).

-- Human appearances approximate Evocii; no dedicated Evocii client template is used.
hutta_evocii_refugee = Creature:new {
	objectName = "",
	customName = "an Evocii refugee",
	randomNameType = NAME_GENERIC,
	randomNameTag = true,
	mobType = MOB_NPC,
	socialGroup = "townsperson",
	faction = "townsperson",
	level = 4,
	chanceHit = 0.24,
	damageMin = 40,
	damageMax = 45,
	baseXp = 62,
	baseHAM = 113,
	baseHAMmax = 138,
	armor = 0,
	resists = {0,0,0,0,0,0,0,-1,-1},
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
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/dressed_myyydril_refugee_f_01.iff",
		"object/mobile/dressed_myyydril_refugee_f_02.iff",
		"object/mobile/dressed_myyydril_refugee_f_03.iff",
		"object/mobile/dressed_myyydril_refugee_f_04.iff",
		"object/mobile/dressed_myyydril_refugee_m_01.iff",
		"object/mobile/dressed_myyydril_refugee_m_02.iff",
		"object/mobile/dressed_myyydril_refugee_m_03.iff"},
	lootGroups = {},

	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	
	primaryAttacks = {},
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hutta_evocii_refugee, "hutta_evocii_refugee")
