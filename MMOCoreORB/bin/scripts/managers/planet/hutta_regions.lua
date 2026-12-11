-- Solo: Nal Hutta regions (docs/planets/NAL-HUTTA.md). From Stardust 3's hutta_regions.lua (AGPL-3.0); the names
-- come from string/en/hutta_region_names.stf in DevKit/mods/hutta.
-- {"regionName", xCenter, yCenter, shape and size, tier, {"spawnGroup1", ...}, maxSpawnLimit}

require("scripts.managers.planet.regions")

hutta_regions = {
	{"@hutta_region_names:bilbousa", -746, 1645, {CIRCLE, 800}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	{"@hutta_region_names:abandoned_spice_mine", 1500, 4288, {CIRCLE, 200}, NOBUILDZONEAREA + NAMEDREGION},
	{"@hutta_region_names:eastern_grime", 4892, 1757, {CIRCLE, 450}, NOBUILDZONEAREA + NAMEDREGION},
	-- wildlife, pirates, smugglers and Jabba's camps everywhere else (custom_scripts/mobile/hutta/hutta_world.lua)
	{"@hutta_region_names:world_spawner", 0, 0, {RECTANGLE, 0, 0}, SPAWNAREA + WORLDSPAWNAREA, {"hutta_world"}, 2048},
}
