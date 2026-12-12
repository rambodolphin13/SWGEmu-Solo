-- Solo (goal 7, nge_kashyyyk_npcs): NPC group kash_forlorn_wookiees
kash_forlorn_wookiees = Lair:new {
	mobiles = {{"kash_forlorn_wookiee",3}},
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

addLairTemplate("kash_forlorn_wookiees", kash_forlorn_wookiees)
