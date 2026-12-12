-- Solo (goal 7, nge_creatures2): lair for kash_bolotaur
kash_bolotaur_lair = Lair:new {
	mobiles = {{"kash_bolotaur", 1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_thicket_large.iff"}
}

addLairTemplate("kash_bolotaur_lair", kash_bolotaur_lair)
