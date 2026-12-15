-- Solo (goal 7, nge_planet_npcs): NPC group hoth_snowtrooper_patrol
hoth_snowtrooper_patrol = Lair:new {
	mobiles = {{"hoth_snowtrooper",3},{"hoth_snowtrooper_sergeant",1}},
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

addLairTemplate("hoth_snowtrooper_patrol", hoth_snowtrooper_patrol)
