-- Solo (goal 7, nge_kashyyyk_npcs): NPC group kash_feral_wookiees
kash_feral_wookiees = Lair:new {
	mobiles = {{"kash_feral_wookiee",4}},
	spawnLimit = 15,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	missionBuilding = "object/tangible/lair/base/poi_all_lair_dead_log_large.iff",
	buildingType = "none"
}

addLairTemplate("kash_feral_wookiees", kash_feral_wookiees)
