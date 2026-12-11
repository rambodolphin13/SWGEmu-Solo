-- Solo: Mustafar, goal 7. docs/planets/MUSTAFAR.md.
-- Main map: the four NGE buildout quadrants, x -6880..1120, z -1024..6976. East of x 1552 and south of z -1024 are the
-- NGE instance areas (volcano, droid army, caves, factories, Old Republic facility) placed on the same terrain; the
-- snapshot keeps the first instance of each. Exclusion circles follow Stardust 3 (AGPL Core3 fork,
-- managers/planet/mustafar_regions.lua); wildlife areas are ours (Stardust's come from SOE DSRC data).
require("scripts.managers.planet.regions")

mustafar_regions = {
	-- instance areas and the far edges: no building, no wild spawns
	{"mustafar_instances_east", 1200, -8192, {RECTANGLE, 8192, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_instances_south", -8192, -8192, {RECTANGLE, 1200, -1030}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_edge_west", -8192, -1030, {RECTANGLE, -6880, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_edge_north", -6880, 6976, {RECTANGLE, 1200, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},

	-- settlements and POIs
	{"@mustafar_region_names:mensix_mining_facility", -2560, 1640, {CIRCLE, 220}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	{"mustafar_sw_bandit_camp", -6029, 0, {CIRCLE, 100}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_striking_miner_camp", -5335, 4429, {CIRCLE, 200}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_blackguard_jedi_ruins", -4373, 3255, {CIRCLE, 200}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_nw_jedi_ruins", -5424, 6028, {CIRCLE, 200}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"mustafar_storm_lord_ruins", 193, 4163, {CIRCLE, 300}, NOBUILDZONEAREA},
	{"mustafar_old_mining_facility", -2417, 911, {CIRCLE, 200}, NOBUILDZONEAREA},

	-- wildlife (spawn groups in custom_scripts/mobile/nge_planets/spawn/)
	{"mustafar_smoking_forest", -6358, 3041, {RECTANGLE, -4250, 6348}, SPAWNAREA, {"mustafar_smoking_forest"}, 96},
	{"mustafar_burning_plains", -4000, 4440, {RECTANGLE, -2020, 6140}, SPAWNAREA, {"mustafar_burning_plains"}, 96},
	{"mustafar_nesting_grounds", -2175, 2074, {RECTANGLE, -1036, 4886}, SPAWNAREA, {"mustafar_nesting_grounds"}, 96},
	{"mustafar_crystal_flats", -6142, -8, {RECTANGLE, -2840, 2676}, SPAWNAREA, {"mustafar_crystal_flats"}, 96},
	{"mustafar_mining_area", -3658, -320, {RECTANGLE, 330, 1382}, SPAWNAREA, {"mustafar_mining_area"}, 96},
	{"mustafar_berkens_flow", -970, 2120, {RECTANGLE, 580, 6348}, SPAWNAREA, {"mustafar_berkens_flow"}, 96},
}
