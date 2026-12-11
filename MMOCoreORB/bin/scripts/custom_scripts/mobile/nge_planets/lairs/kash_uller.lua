-- Solo (goal 7): lair for kash_uller (creatures/kash_uller.lua)
kash_uller_lair = Lair:new {
	mobiles = {{"kash_uller", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"}
}

addLairTemplate("kash_uller_lair", kash_uller_lair)

kash_uller_herd = Lair:new {
	mobiles = {{"kash_uller", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_uller_herd", kash_uller_herd)
