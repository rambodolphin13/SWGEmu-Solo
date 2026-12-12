-- Solo: Hoth wildlife (docs/planets/HOTH.md). The client has the tauntaun (object/mobile/tauntaun_hue.iff, stock
-- pre-CU art) but no wampa, so Hoth gets tauntauns plus stock cold-world packs (huurton, graul, mynock).
-- The tauntaun idea and level band follow SWG Ghosts (AGPL Core3 server, mobile/hoth/tauntaun.lua, Reference
-- Library); the numbers are ours, from stock pre-CU creatures of the same level. No pet control device exists on
-- the client (object/intangible/pet/shared_tauntaun*), so tauntauns cannot be tamed.

hoth_tauntaun = Creature:new {
	customName = "a tauntaun",
	socialGroup = "tauntaun",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 14,
	chanceHit = 0.3,
	damageMin = 140,
	damageMax = 150,
	baseXp = 714,
	baseHAM = 2000,
	baseHAMmax = 2400,
	armor = 0,
	resists = {10,10,0,0,0,30,0,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 120,
	hideType = "hide_wooly",
	hideAmount = 90,
	boneType = "bone_mammal",
	boneAmount = 60,
	milkType = "milk_wild",
	milk = 50,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = ATTACKABLE,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/tauntaun_hue.iff"},
	hues = { 0, 1, 2, 3, 4, 5, 6, 7 },
	scale = 1.1,
	lootGroups = {
		{
			groups = {
				{group = "hoth_tauntaun_parts", chance = 10000000}
			},
			lootChance = 1500000 -- Solo (goal 7, nge_creature_loot)
		},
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
	primaryAttacks = { {"stunattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hoth_tauntaun, "hoth_tauntaun")

hoth_tauntaun_bull = Creature:new {
	customName = "a tauntaun bull",
	socialGroup = "tauntaun",
	faction = "",
	mobType = MOB_HERBIVORE,
	level = 24,
	chanceHit = 0.35,
	damageMin = 210,
	damageMax = 220,
	baseXp = 2443,
	baseHAM = 6300,
	baseHAMmax = 7700,
	armor = 0,
	resists = {20,20,10,10,10,40,10,-1,-1},
	meatType = "meat_herbivore",
	meatAmount = 180,
	hideType = "hide_wooly",
	hideAmount = 140,
	boneType = "bone_mammal",
	boneAmount = 90,
	milk = 0,
	tamingChance = 0,
	ferocity = 4,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = HERD,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/tauntaun_hue.iff"},
	hues = { 0, 1, 2, 3, 4, 5, 6, 7 },
	scale = 1.3,
	lootGroups = {
		{
			groups = {
				{group = "hoth_tauntaun_parts", chance = 10000000}
			},
			lootChance = 1500000 -- Solo (goal 7, nge_creature_loot)
		},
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
	primaryAttacks = { {"dizzyattack",""}, {"knockdownattack",""} },
	secondaryAttacks = { }
}

CreatureTemplates:addCreatureTemplate(hoth_tauntaun_bull, "hoth_tauntaun_bull")
