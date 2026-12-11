-- Solo: Hoth lairs (docs/planets/HOTH.md). Herd = no building (as SWG Ghosts' hoth_tauntaun_pack); lair = a stock
-- crevice building with bulls guarding it.

hoth_tauntaun_herd = Lair:new {
	mobiles = {{"hoth_tauntaun", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hoth_tauntaun_herd", hoth_tauntaun_herd)

hoth_tauntaun_lair = Lair:new {
	mobiles = {{"hoth_tauntaun", 2}, {"hoth_tauntaun_bull", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsEasy = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsMedium = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/lair_base_crevice_light.iff"}
}

addLairTemplate("hoth_tauntaun_lair", hoth_tauntaun_lair)
