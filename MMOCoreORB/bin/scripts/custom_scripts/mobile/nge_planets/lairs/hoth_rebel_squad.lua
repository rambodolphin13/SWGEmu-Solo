-- Solo (goal 7, nge_planet_npcs): NPC group hoth_rebel_squad
hoth_rebel_squad = Lair:new {
	mobiles = {{"hoth_rebel_lieutenant",1},{"hoth_rebel_trooper",3}},
	spawnLimit = 15,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	missionBuilding = "object/tangible/lair/base/poi_all_lair_dead_log_large.iff",
	buildingType = "none"
}

addLairTemplate("hoth_rebel_squad", hoth_rebel_squad)
