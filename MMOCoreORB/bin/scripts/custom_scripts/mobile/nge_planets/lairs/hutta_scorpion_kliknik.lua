-- Solo (goal 7, nge_creatures3): lair for hutta_scorpion_kliknik
hutta_scorpion_kliknik_lair = Lair:new {
	mobiles = {{"hutta_scorpion_kliknik", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"}
}

addLairTemplate("hutta_scorpion_kliknik_lair", hutta_scorpion_kliknik_lair)
