-- Solo (goal 7, nge_creatures2): lair for must_xandank_patriarch
must_xandank_patriarch_lair = Lair:new {
	mobiles = {{"must_xandank_patriarch", 1}},
	spawnLimit = 1,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"}
}

addLairTemplate("must_xandank_patriarch_lair", must_xandank_patriarch_lair)
