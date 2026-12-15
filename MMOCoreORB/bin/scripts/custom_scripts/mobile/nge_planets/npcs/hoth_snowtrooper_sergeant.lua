-- Solo (goal 7, nge_planet_npcs): written by DevKit/mods/nge_planet_npcs/tools/npcs.py. Combat numbers: stock stormtrooper_squad_leader (level 27) x 34/27.
hoth_snowtrooper_sergeant = Creature:new {
	customName = "a snowtrooper sergeant",
	mobType = MOB_NPC,
	socialGroup = "imperial",
	faction = "imperial",
	level = 34,
	chanceHit = 0.37,
	damageMin = 330,
	damageMax = 340,
	baseXp = 3550,
	baseHAM = 10200,
	baseHAMmax = 12470,
	armor = 0,
	resists = {20,20,20,-1,30,-1,30,-1,-1},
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
	creatureBitmask = PACK + KILLER,
	optionsBitmask = AIENABLED,
	diet = HERBIVORE,
	scale = 1.05,

	outfit = "hoth_snowtrooper_outfit",
	templates = {"object/mobile/human_male.iff"},
	lootGroups = {
		{
			groups = {
				{group = "imperial_stormtrooper_tier_1", chance = 10000000}
			}
		}
	},

	-- Primary and secondary weapon should be different types (rifle/carbine, carbine/pistol, rifle/unarmed, etc)
	-- Unarmed should be put on secondary unless the mobile doesn't use weapons, in which case "unarmed" should be put primary and "none" as secondary
	primaryWeapon = "stormtrooper_carbine",
	secondaryWeapon = "stormtrooper_pistol",
	thrownWeapon = "thrown_weapons",

	conversationTemplate = "",
	reactionStf = "@npc_reaction/stormtrooper",
	personalityStf = "@hireling/hireling_stormtrooper",

	-- primaryAttacks and secondaryAttacks should be separate skill groups specific to the weapon type listed in primaryWeapon and secondaryWeapon
	-- Use merge() to merge groups in creatureskills.lua together. If a weapon is set to "none", set the attacks variable to empty brackets
	primaryAttacks = merge(carbineermaster,marksmanmaster),
	secondaryAttacks = merge(pistoleermaster,marksmanmaster)
}

CreatureTemplates:addCreatureTemplate(hoth_snowtrooper_sergeant, "hoth_snowtrooper_sergeant")
