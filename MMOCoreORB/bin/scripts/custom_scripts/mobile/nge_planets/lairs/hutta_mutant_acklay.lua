-- Solo (goal 7, nge_creatures3): lair for hutta_mutant_acklay
hutta_mutant_acklay_lair = Lair:new {
	mobiles = {{"hutta_mutant_acklay", 1}},
	spawnLimit = 1,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"}
}

addLairTemplate("hutta_mutant_acklay_lair", hutta_mutant_acklay_lair)
