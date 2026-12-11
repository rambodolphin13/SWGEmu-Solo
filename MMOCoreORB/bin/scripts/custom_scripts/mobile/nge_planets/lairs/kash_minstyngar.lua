-- Solo (goal 7): lair for kash_minstyngar (creatures/kash_minstyngar.lua)
kash_minstyngar_lair = Lair:new {
	mobiles = {{"kash_minstyngar", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"}
}

addLairTemplate("kash_minstyngar_lair", kash_minstyngar_lair)

kash_minstyngar_herd = Lair:new {
	mobiles = {{"kash_minstyngar", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("kash_minstyngar_herd", kash_minstyngar_herd)
