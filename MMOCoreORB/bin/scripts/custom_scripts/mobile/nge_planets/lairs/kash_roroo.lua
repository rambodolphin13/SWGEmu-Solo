-- Solo (goal 7, nge_creatures2): lair for kash_roroo
kash_roroo_herd = Lair:new {
	mobiles = {{"kash_roroo", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_roroo_herd", kash_roroo_herd)
