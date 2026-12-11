-- Solo (goal 7): lair for kash_mouf (creatures/kash_mouf.lua)
kash_mouf_lair = Lair:new {
	mobiles = {{"kash_mouf", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"}
}

addLairTemplate("kash_mouf_lair", kash_mouf_lair)

kash_mouf_herd = Lair:new {
	mobiles = {{"kash_mouf", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_mouf_herd", kash_mouf_herd)
