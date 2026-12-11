-- Solo (goal 7): lair for kash_webweaver (creatures/kash_webweaver.lua)
kash_webweaver_lair = Lair:new {
	mobiles = {{"kash_webweaver", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"}
}

addLairTemplate("kash_webweaver_lair", kash_webweaver_lair)

kash_webweaver_herd = Lair:new {
	mobiles = {{"kash_webweaver", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_webweaver_herd", kash_webweaver_herd)
