-- Solo (goal 7, nge_creatures3): lair for hutta_finned_blaggart
hutta_finned_blaggart_lair = Lair:new {
	mobiles = {{"hutta_finned_blaggart", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"}
}

addLairTemplate("hutta_finned_blaggart_lair", hutta_finned_blaggart_lair)
