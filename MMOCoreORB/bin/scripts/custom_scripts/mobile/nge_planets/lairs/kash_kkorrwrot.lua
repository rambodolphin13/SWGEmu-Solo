-- Solo (goal 7): lair for kash_kkorrwrot (creatures/kash_kkorrwrot.lua)
kash_kkorrwrot_lair = Lair:new {
	mobiles = {{"kash_kkorrwrot", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"}
}

addLairTemplate("kash_kkorrwrot_lair", kash_kkorrwrot_lair)

kash_kkorrwrot_herd = Lair:new {
	mobiles = {{"kash_kkorrwrot", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_kkorrwrot_herd", kash_kkorrwrot_herd)
