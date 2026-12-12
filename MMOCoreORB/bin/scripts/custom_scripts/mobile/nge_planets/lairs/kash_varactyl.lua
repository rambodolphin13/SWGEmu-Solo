-- Solo (goal 7, nge_creatures2): lair for kash_varactyl
kash_varactyl_herd = Lair:new {
	mobiles = {{"kash_varactyl", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_varactyl_herd", kash_varactyl_herd)
