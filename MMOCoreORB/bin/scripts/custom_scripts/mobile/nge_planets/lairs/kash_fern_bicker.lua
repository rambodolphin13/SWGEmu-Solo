-- Solo (goal 7, nge_creatures2): lair for kash_fern_bicker
kash_fern_bicker_herd = Lair:new {
	mobiles = {{"kash_fern_bicker", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_fern_bicker_herd", kash_fern_bicker_herd)
