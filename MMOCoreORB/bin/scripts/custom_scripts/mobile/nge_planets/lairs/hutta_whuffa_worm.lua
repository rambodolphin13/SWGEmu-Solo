-- Solo (goal 7, nge_creatures3): lair for hutta_whuffa_worm
hutta_whuffa_worm_group = Lair:new {
	mobiles = {{"hutta_whuffa_worm", 1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_whuffa_worm_group", hutta_whuffa_worm_group)
