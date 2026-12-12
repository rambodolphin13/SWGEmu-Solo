-- Solo (goal 7, nge_mustafar_npcs): NPC group must_mustafarian_band
must_mustafarian_band = Lair:new {
	mobiles = {{"must_mustafarian_01",2},{"must_mustafarian_02",2},{"must_mustafarian_elder",1},{"must_scout",1}},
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

addLairTemplate("must_mustafarian_band", must_mustafarian_band)
