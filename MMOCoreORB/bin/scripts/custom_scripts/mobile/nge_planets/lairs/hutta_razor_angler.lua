-- Solo (goal 7, nge_creatures3): lair for hutta_razor_angler
hutta_razor_angler_lair = Lair:new {
	mobiles = {{"hutta_razor_angler", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsMedium = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"}
}

addLairTemplate("hutta_razor_angler_lair", hutta_razor_angler_lair)
