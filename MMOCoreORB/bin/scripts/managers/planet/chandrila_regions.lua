-- Solo: Chandrila (docs/planets/CHANDRILA.md). 16 km, plains and forest from -100 to 700 m, sea at 0.
-- City circles as in the client's datatables/clientregion/chandrila.iff (and Stardust 3's chandrila_regions.lua).
-- {"regionName", xCenter, yCenter, shape and size, tier, {"spawnGroup1", ...}, maxSpawnLimit}
require("scripts.managers.planet.regions")

chandrila_regions = {
	{"@chandrila_region_names:dearic", 294, -2938, {CIRCLE, 800}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	{"@chandrila_region_names:nashal", -5255, 292, {CIRCLE, 400}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	-- Black Sun outpost and cloning facility in the north (snapshot)
	{"chandrila_black_sun_outpost", -100, 4670, {CIRCLE, 150}, NOSPAWNAREA + NOBUILDZONEAREA},
	-- wildlife everywhere else (custom_scripts/mobile/chandrila/chandrila_world.lua)
	{"@chandrila_region_names:world_spawner", 0, 0, {RECTANGLE, 0, 0}, SPAWNAREA + WORLDSPAWNAREA, {"chandrila_world"}, 2048},
}
