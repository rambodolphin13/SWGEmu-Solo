-- Solo (goal 7, nge_creatures3): lair for hutta_painted_spat
hutta_painted_spat_group = Lair:new {
	mobiles = {{"hutta_painted_spat", 1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_painted_spat_group", hutta_painted_spat_group)
