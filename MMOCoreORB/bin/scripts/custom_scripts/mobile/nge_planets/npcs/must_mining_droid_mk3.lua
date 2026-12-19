-- Solo (goal 7, nge_mustafar_npcs): written by DevKit/mods/nge_mustafar_npcs/tools/npcs.py. Combat numbers: stock death_watch_blastromech (level 80) x 82/80, resists of black_sun_henchman.
must_mining_droid_mk3 = Creature:new {
	customName = "a malfunctioning mining droid (Mark III)",
	socialGroup = "must_mining_droid",
	faction = "",
	mobType = MOB_DROID,
	level = 82,
	chanceHit = 0.75,
	damageMin = 530,
	damageMax = 770,
	baseXp = 7860,
	baseHAM = 12300,
	baseHAMmax = 15370,
	armor = 1,
	resists = {35,35,50,25,45,60,25,30,-1},
	meatType = "",
	meatAmount = 0,
	hideType = "",
	hideAmount = 0,
	boneType = "",
	boneAmount = 0,
	milk = 0,
	tamingChance = 0,
	ferocity = 0,
	pvpBitmask = AGGRESSIVE + ATTACKABLE + ENEMY,
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,

	templates = {"object/mobile/som/must_mining_droid_mark_03.iff"},

	lootGroups = {
		{
			groups = {
				{group = "junk", chance = 10000000}
			}
		}
	},
	conversationTemplate = "",
	defaultWeapon = "object/weapon/ranged/droid/droid_astromech_ranged.iff",
	defaultAttack = "attack",
	primaryAttacks = {{"attack", ""}},
}

CreatureTemplates:addCreatureTemplate(must_mining_droid_mk3, "must_mining_droid_mk3")
