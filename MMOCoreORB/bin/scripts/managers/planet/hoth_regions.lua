-- Solo: Hoth (docs/planets/HOTH.md). 16 km map, flat ice plain around the outpost (height 0), hills to 278 m.
-- {"regionName", xCenter, yCenter, shape and size, tier, {"spawnGroup1", ...}, maxSpawnLimit}
require("scripts.managers.planet.regions")

hoth_regions = {
	-- the outpost (client region name: Scavenger Starport, 250 m in datatables/clientregion/hoth.iff)
	{"@hoth_region_names:hothstarport", 0, -2000, {CIRCLE, 250}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	-- the four ice caves (snapshot/hoth.ws): no building on top of them
	{"hoth_ice_cave_01", -623, 2292, {CIRCLE, 120}, NOBUILDZONEAREA},
	{"hoth_ice_cave_02", -543, 2674, {CIRCLE, 120}, NOBUILDZONEAREA},
	{"hoth_ice_cave_03", -75, 2969, {CIRCLE, 120}, NOBUILDZONEAREA},
	{"hoth_ice_cave_04", -385, 2436, {CIRCLE, 120}, NOBUILDZONEAREA},
	-- wildlife everywhere else (custom_scripts/mobile/hoth/hoth_world.lua)
	{"@hoth_region_names:world_spawner", 0, 0, {RECTANGLE, 0, 0}, SPAWNAREA + WORLDSPAWNAREA, {"hoth_world"}, 2048},
}
