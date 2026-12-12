-- Solo (goal 7, nge_creatures2): lair for kash_uwari_beetle
kash_uwari_beetle_lair = Lair:new {
	mobiles = {{"kash_uwari_beetle", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_dead_log_large.iff"}
}

addLairTemplate("kash_uwari_beetle_lair", kash_uwari_beetle_lair)
