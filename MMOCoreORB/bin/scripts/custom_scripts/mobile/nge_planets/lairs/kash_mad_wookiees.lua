-- Solo (goal 7, nge_kashyyyk_npcs): NPC group kash_mad_wookiees
kash_mad_wookiees = Lair:new {
	mobiles = {{"kash_mad_wookiee",2},{"kash_anguished_wookiee",1}},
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

addLairTemplate("kash_mad_wookiees", kash_mad_wookiees)
