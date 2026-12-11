-- Solo (goal 7): lair for must_jundak (creatures/must_jundak.lua)
must_jundak_lair = Lair:new {
	mobiles = {{"must_jundak", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_rocks_large_evil_fire_small.iff"}
}

addLairTemplate("must_jundak_lair", must_jundak_lair)

must_jundak_herd = Lair:new {
	mobiles = {{"must_jundak", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("must_jundak_herd", must_jundak_herd)
