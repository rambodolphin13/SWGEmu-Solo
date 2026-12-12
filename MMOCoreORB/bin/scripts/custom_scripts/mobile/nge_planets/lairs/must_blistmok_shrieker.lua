-- Solo (goal 7, nge_creatures2): lair for must_blistmok_shrieker
must_blistmok_shrieker_herd = Lair:new {
	mobiles = {{"must_blistmok_shrieker", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("must_blistmok_shrieker_herd", must_blistmok_shrieker_herd)
