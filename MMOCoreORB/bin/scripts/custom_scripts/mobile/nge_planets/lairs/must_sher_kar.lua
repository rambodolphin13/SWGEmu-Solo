-- Solo (goal 7, nge_creatures2): lair for must_sher_kar
must_sher_kar_lair = Lair:new {
	mobiles = {{"must_sher_kar", 1}},
	spawnLimit = 1,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff"}
}

addLairTemplate("must_sher_kar_lair", must_sher_kar_lair)
