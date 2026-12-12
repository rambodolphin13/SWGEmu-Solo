-- Solo (goal 7, nge_creatures2): lair for must_xandank_onyx_plated
must_xandank_onyx_plated_lair = Lair:new {
	mobiles = {{"must_xandank_onyx_plated", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"}
}

addLairTemplate("must_xandank_onyx_plated_lair", must_xandank_onyx_plated_lair)
