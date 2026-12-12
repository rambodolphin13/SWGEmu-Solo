-- Solo (goal 7, nge_creatures2): written by DevKit/mods/nge_creatures2/tools/creatures.py. Combat numbers: stock thune_herd_leader (level 48).
kash_bolotaur = Creature:new {
	customName = "a bolotaur",
	socialGroup = "kash_bolotaur",
	faction = "",
	mobType = MOB_CARNIVORE,
	level = 48,
	chanceHit = 0.48,
	damageMin = 375,
	damageMax = 460,
	baseXp = 4734,
	baseHAM = 9800,
	baseHAMmax = 12000,
	armor = 1,
	resists = {140,160,0,-1,-1,0,0,-1,-1},
	meatType = "meat_carnivore",
	meatAmount = 135,
	hideType = "hide_wooly",
	hideAmount = 150,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	ferocity = 0,
	tamingChance = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = KILLER,
	optionsBitmask = AIENABLED,
	diet = CARNIVORE,

	templates = {"object/mobile/bolotaur.iff"},
	lootGroups = {
		{
			groups = {
				{group = "kash_bolotaur_nge_parts", chance = 10000000}
			},
			lootChance = 1500000
		},
		{
			groups = {
				{group = "kashyyyk_relics", chance = 10000000}
			},
			lootChance = 500000
		},
	},
	primaryWeapon = "unarmed",
	secondaryWeapon = "none",
	conversationTemplate = "",
	primaryAttacks = { {"knockdownattack",""},{"intimidationattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(kash_bolotaur, "kash_bolotaur")
