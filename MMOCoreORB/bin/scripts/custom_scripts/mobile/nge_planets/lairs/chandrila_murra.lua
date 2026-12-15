-- Solo (goal 7, nge_creatures3): lair for chandrila_murra
chandrila_murra_group = Lair:new {
	mobiles = {{"chandrila_murra", 1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("chandrila_murra_group", chandrila_murra_group)
