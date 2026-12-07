-- Living World phase C spike (LAYER-1-SPEC.md section 10): a hunter resident that can fight a creature.
-- Used only by the GM test command `lw hunt`; not part of any roster.
lw_spike_hunter = Creature:new {
	customName = "Spike Hunter",
	socialGroup = "lw_hunter",
	faction = "",
	mobType = MOB_NPC,
	level = 12,
	chanceHit = 0.3,
	damageMin = 120,
	damageMax = 140,
	baseXp = 0,
	baseHAM = 1800,
	baseHAMmax = 1800,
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
	pvpBitmask = ATTACKABLE,
	creatureBitmask = NONE,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = { "object/mobile/dressed_bountyhunter_trainer_01.iff" },
	lootGroups = {},

	primaryWeapon = "ranged_weapons",
	secondaryWeapon = "unarmed",
	conversationTemplate = "",
	primaryAttacks = merge(brawlermid, marksmanmid),
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(lw_spike_hunter, "lw_spike_hunter")
