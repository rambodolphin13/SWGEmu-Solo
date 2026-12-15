-- Solo (goal 7, nge_creatures3): lair for hutta_bane_back_spider
hutta_bane_back_spider_lair = Lair:new {
	mobiles = {{"hutta_bane_back_spider", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsMedium = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"}
}

addLairTemplate("hutta_bane_back_spider_lair", hutta_bane_back_spider_lair)
