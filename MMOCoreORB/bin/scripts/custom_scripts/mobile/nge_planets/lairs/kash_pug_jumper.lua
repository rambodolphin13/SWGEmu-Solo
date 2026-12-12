-- Solo (goal 7, nge_creatures2): lair for kash_pug_jumper
kash_pug_jumper_herd = Lair:new {
	mobiles = {{"kash_pug_jumper", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_pug_jumper_herd", kash_pug_jumper_herd)
