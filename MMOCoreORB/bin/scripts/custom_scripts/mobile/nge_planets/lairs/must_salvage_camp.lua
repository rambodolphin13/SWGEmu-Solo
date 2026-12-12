-- Solo (goal 7, nge_mustafar_npcs): NPC group must_salvage_camp
must_salvage_camp = Lair:new {
	mobiles = {{"must_salvage_bandit",3},{"must_salvage_boss",1}},
	spawnLimit = 15,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	missionBuilding = "object/tangible/lair/base/poi_all_lair_rock_shelter_large_evil_fire_small.iff",
	buildingType = "none"
}

addLairTemplate("must_salvage_camp", must_salvage_camp)
