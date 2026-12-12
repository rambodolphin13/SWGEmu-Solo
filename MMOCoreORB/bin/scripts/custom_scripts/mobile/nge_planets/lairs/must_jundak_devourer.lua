-- Solo (goal 7, nge_creatures2): lair for must_jundak_devourer
must_jundak_devourer_lair = Lair:new {
	mobiles = {{"must_jundak_devourer", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"}
}

addLairTemplate("must_jundak_devourer_lair", must_jundak_devourer_lair)
