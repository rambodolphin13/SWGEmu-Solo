-- Solo (goal 7, nge_planet_npcs): NPC group hoth_imperial_scouting_party
hoth_imperial_scouting_party = Lair:new {
	mobiles = {{"hoth_imperial_officer",1},{"hoth_snowtrooper",2},{"hoth_probe_droid",1}},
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

addLairTemplate("hoth_imperial_scouting_party", hoth_imperial_scouting_party)
