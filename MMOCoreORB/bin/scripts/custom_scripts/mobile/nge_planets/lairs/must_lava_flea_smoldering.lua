-- Solo (goal 7, nge_creatures2): lair for must_lava_flea_smoldering
must_lava_flea_smoldering_herd = Lair:new {
	mobiles = {{"must_lava_flea_smoldering", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("must_lava_flea_smoldering_herd", must_lava_flea_smoldering_herd)
