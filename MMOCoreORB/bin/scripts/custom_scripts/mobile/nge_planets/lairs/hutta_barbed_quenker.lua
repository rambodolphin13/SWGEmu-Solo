-- Solo (goal 7, nge_creatures3): lair for hutta_barbed_quenker
hutta_barbed_quenker_lair = Lair:new {
	mobiles = {{"hutta_barbed_quenker", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"}
}

addLairTemplate("hutta_barbed_quenker_lair", hutta_barbed_quenker_lair)
