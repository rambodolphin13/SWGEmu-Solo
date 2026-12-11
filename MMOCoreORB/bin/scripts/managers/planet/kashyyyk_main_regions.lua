-- Solo: Kashyyyk main zone (Kachirho), goal 7. docs/planets/KASHYYYK.md.
-- Coordinates are kashyyyk_main world coordinates (NGE buildout x/z minus 4096), the same as snapshot/kashyyyk_main.ws.
-- The playable area is about -1024..1024 (the buildout clip rectangle; the terrain is 4 km wide).
-- Exclusion circles follow Stardust 3 (AGPL Core3 fork, managers/planet/kashyyyk_main_regions.lua).
require("scripts.managers.planet.regions")

kashyyyk_main_regions = {
	-- edges of the playable area: no building, no spawns outside the buildout clip rectangle
	{"kashyyyk_main_edge_north", -2048, 1000, {RECTANGLE, 2048, 2048}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kashyyyk_main_edge_south", -2048, -2048, {RECTANGLE, 2048, -830}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kashyyyk_main_edge_west", -2048, -830, {RECTANGLE, -1010, 1000}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kashyyyk_main_edge_east", 1010, -830, {RECTANGLE, 2048, 1000}, NOSPAWNAREA + NOBUILDZONEAREA},

	-- Kachirho and the camps of the main map
	{"@kashyyyk_main_region_names:kachirho", -500, -100, {CIRCLE, 250}, NOSPAWNAREA + NOBUILDZONEAREA + NAMEDREGION},
	{"kachirho_north_arches", -556, 158, {CIRCLE, 40}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_west_slave_camp", 154, 157, {CIRCLE, 90}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_east_slave_camp", 520, 351, {CIRCLE, 140}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_east_homestead", 302, -181, {CIRCLE, 60}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_north_ruined_huts", 172, 565, {CIRCLE, 75}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_east_weapon_camp", 782, 298, {CIRCLE, 30}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_north_camp", -342, 649, {CIRCLE, 120}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_northeast_camp", 586, 734, {CIRCLE, 30}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"kachirho_southeast_camp", 553, -645, {CIRCLE, 35}, NOSPAWNAREA + NOBUILDZONEAREA},

	-- wildlife (spawn groups in custom_scripts/mobile/nge_planets/spawn/)
	{"kashyyyk_main_forest", -1000, -820, {RECTANGLE, 1000, 990}, SPAWNAREA, {"kashyyyk_main_forest"}, 96},
}
