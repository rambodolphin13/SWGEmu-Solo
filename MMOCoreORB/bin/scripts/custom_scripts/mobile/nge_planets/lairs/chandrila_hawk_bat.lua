-- Solo (goal 7, nge_creatures3): lair for chandrila_hawk_bat
chandrila_hawk_bat_group = Lair:new {
	mobiles = {{"chandrila_hawk_bat", 1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("chandrila_hawk_bat_group", chandrila_hawk_bat_group)
