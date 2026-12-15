-- Solo (goal 7, nge_planet_npcs): NPC group chandrila_black_sun_gang
chandrila_black_sun_gang = Lair:new {
	mobiles = {{"chandrila_black_sun_runner",2},{"chandrila_black_sun_smuggler",1},{"chandrila_black_sun_enforcer",1}},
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

addLairTemplate("chandrila_black_sun_gang", chandrila_black_sun_gang)
