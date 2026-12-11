-- Solo (goal 7): lair for kash_katarn (creatures/kash_katarn.lua)
kash_katarn_lair = Lair:new {
	mobiles = {{"kash_katarn", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"}
}

addLairTemplate("kash_katarn_lair", kash_katarn_lair)

kash_katarn_herd = Lair:new {
	mobiles = {{"kash_katarn", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_katarn_herd", kash_katarn_herd)
