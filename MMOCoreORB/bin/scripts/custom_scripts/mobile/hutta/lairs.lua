-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/lair/{creature_dynamic,creature_lair,npc_dynamic}/hutta_*.lua); changes: only the lairs hutta_world uses.

hutta_anooba_pack = Lair:new {
	mobiles = {{"hutta_anooba",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_anooba_pack", hutta_anooba_pack)

hutta_akk_dog_pack = Lair:new {
	mobiles = {{"hutta_akk_dog",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_akk_dog_pack", hutta_akk_dog_pack)

hutta_whirlbat_pack = Lair:new {
	mobiles = {{"hutta_whirlbat",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_whirlbat_pack", hutta_whirlbat_pack)

hutta_navora_frog_pack = Lair:new {
	mobiles = {{"hutta_navora_frog",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_navora_frog_pack", hutta_navora_frog_pack)

hutta_slime_pod_pack = Lair:new {
	mobiles = {{"hutta_slime_pod",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_slime_pod_pack", hutta_slime_pod_pack)

hutta_marsh_spider_pack = Lair:new {
	mobiles = {{"hutta_marsh_spider",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_marsh_spider_pack", hutta_marsh_spider_pack)

hutta_bog_rodent_pack = Lair:new {
	mobiles = {{"hutta_bog_rodent",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("hutta_bog_rodent_pack", hutta_bog_rodent_pack)

hutta_anooba_lair = Lair:new {
	mobiles = {{"hutta_anooba",1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
}

addLairTemplate("hutta_anooba_lair", hutta_anooba_lair)

hutta_akk_dog_lair = Lair:new {
	mobiles = {{"hutta_akk_dog",1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_warren_small.iff"},
}

addLairTemplate("hutta_akk_dog_lair", hutta_akk_dog_lair)

hutta_whirlbat_lair = Lair:new {
	mobiles = {{"hutta_whirlbat",1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_brambles_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_brambles_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_brambles_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_brambles_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_brambles_small.iff"},
}

addLairTemplate("hutta_whirlbat_lair", hutta_whirlbat_lair)

hutta_navora_frog_lair = Lair:new {
	mobiles = {{"hutta_navora_frog",1}},
	spawnLimit = 12,
	buildingsVeryEasy = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsEasy = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsMedium = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsHard = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
	buildingsVeryHard = {"object/tangible/lair/base/poi_all_lair_leaf_small.iff"},
}

addLairTemplate("hutta_navora_frog_lair", hutta_navora_frog_lair)

hutta_pirate_patrol = Lair:new {
	mobiles = {{"hutta_pirate",3},{"hutta_pirate_captain",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	buildingType = "none"
}

addLairTemplate("hutta_pirate_patrol", hutta_pirate_patrol)

hutta_spice_smuggler_patrol = Lair:new {
	mobiles = {{"hutta_spice_smuggler",3},{"hutta_weequay_ruffian",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	buildingType = "none"
}

addLairTemplate("hutta_spice_smuggler_patrol", hutta_spice_smuggler_patrol)

hutta_cartel_patrol = Lair:new {
	mobiles = {{"hutta_cartel_enforcer",3},{"gamorrean_guard",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	buildingType = "none"
}

addLairTemplate("hutta_cartel_patrol", hutta_cartel_patrol)

hutta_weequay_gang = Lair:new {
	mobiles = {{"hutta_weequay_ruffian",3},{"hutta_pirate",1}},
	spawnLimit = 9,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	buildingType = "none"
}

addLairTemplate("hutta_weequay_gang", hutta_weequay_gang)

hutta_evocii_refugees = Lair:new {
	mobiles = {{"hutta_evocii_refugee",1}},
	spawnLimit = 6,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	mobType = "npc",
	buildingType = "none"
}

addLairTemplate("hutta_evocii_refugees", hutta_evocii_refugees)
