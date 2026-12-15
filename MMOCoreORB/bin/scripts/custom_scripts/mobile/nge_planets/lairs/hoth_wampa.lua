-- Solo (goal 7, nge_creatures3): lair for hoth_wampa
hoth_wampa_lair = Lair:new {
	mobiles = {{"hoth_wampa", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large.iff"}
}

addLairTemplate("hoth_wampa_lair", hoth_wampa_lair)
