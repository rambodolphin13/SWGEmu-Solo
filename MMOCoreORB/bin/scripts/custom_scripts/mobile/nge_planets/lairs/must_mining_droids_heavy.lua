-- Solo (goal 7, nge_mustafar_npcs): NPC group must_mining_droids_heavy
must_mining_droids_heavy = Lair:new {
	mobiles = {{"must_mining_droid_mk3",1},{"must_mining_droid_mk2",2}},
	spawnLimit = 15,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	missionBuilding = "object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff",
	buildingType = "none"
}

addLairTemplate("must_mining_droids_heavy", must_mining_droids_heavy)
