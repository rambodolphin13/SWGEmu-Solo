-- Solo (goal 7, nge_creatures2): lair for must_blistmok_trampler
must_blistmok_trampler_lair = Lair:new {
	mobiles = {{"must_blistmok_trampler", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"}
}

addLairTemplate("must_blistmok_trampler_lair", must_blistmok_trampler_lair)
