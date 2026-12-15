-- Solo (goal 7, nge_creatures3): lair for hutta_angler_queen
hutta_angler_queen_lair = Lair:new {
	mobiles = {{"hutta_angler_queen", 1}},
	spawnLimit = 1,
	buildingsVeryEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsMedium = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"}
}

addLairTemplate("hutta_angler_queen_lair", hutta_angler_queen_lair)
