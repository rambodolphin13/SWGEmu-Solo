-- Planet Region Definitions
-- This file has been generated with the SWGEmu World Spawner Tool.
--
-- {"regionName", xCenter, yCenter, shape and size, tier, {"spawnGroup1", ...}, maxSpawnLimit}
-- Shape and size is a table with the following format depending on the shape of the area:
--   - Circle: {CIRCLE, radius}
--   - Rectangle: {RECTANGLE, x2, y2}
--   - Ring: {RING, inner radius, outer radius}
-- Tier is a bit mask with the following possible values where each hexadecimal position is one possible configuration.
-- That means that it is not possible to have both a spawn area and a no spawn area in the same region, but
-- a spawn area that is also a no build zone is possible.

require("scripts.managers.planet.regions")

zeltros_regions = {
	-- No Build Zones
	{"northedge_zeltros_nobuild", -8000, 7640, {RECTANGLE, 8000, 8000}, NOBUILDZONEAREA + NOSPAWNAREA},
	{"westedge_zeltros_nobuild", -8000, -7640, {RECTANGLE, -7640, 7640}, NOBUILDZONEAREA + NOSPAWNAREA},
	{"southedge_zeltros_nobuild", -7995, -8000, {RECTANGLE, 8000, -7640}, NOBUILDZONEAREA + NOSPAWNAREA},
	{"eastedge_zeltros_nobuild", 7640, -7640, {RECTANGLE, 8000, 7640}, NOBUILDZONEAREA + NOSPAWNAREA},
	-- Cities
	{"@zeltros_region_names:zeltros_city", -1200, -3950, {RECTANGLE, 300, -3150}, CITY + NOSPAWNAREA},
	{"@zeltros_region_names:paradise", -3502, -2150, {CIRCLE, 256}, CITY + NOSPAWNAREA},
	{"@zeltros_region_names:cinco_lake", 4146, -1832, {CIRCLE, 250}, CITY + NOSPAWNAREA},
	{"@zeltros_region_names:imir_zel", 4550, 3350, {RECTANGLE, 5000, 3750}, CITY + NOSPAWNAREA},
	-- PoIs
	{"queen_leonies_retreat", 4150, -3157, {CIRCLE, 100}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"retreat_road_ramp", 4120, -2950, {RECTANGLE, 4170, -2700}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"north_bridge_farm", 4145, -720, {CIRCLE, 50}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_imp_base", 2010, -1880, {RECTANGLE, 2110, -1780}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"chantique_cult_stronghold", -7080, 6650, {CIRCLE, 200}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"swamp_jedi_ruins", 1800, 4700, {RECTANGLE, 2250, 5125}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_reb_base", 5530, 1740, {CIRCLE, 100}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_beach_hotel", -1950, -4315, {CIRCLE, 100}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_wke_village", 5500, -6060, {CIRCLE, 175}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_pirate_outpost", -1360, -5680, {CIRCLE, 75}, NOSPAWNAREA + NOBUILDZONEAREA},
	{"zel_chiss_camp", -5580, -1920, {CIRCLE, 100}, NOSPAWNAREA + NOBUILDZONEAREA},
	-- Spawn Areas (Solo: Naboo's newbie groups around the towns, zeltros_world everywhere else)
	{"@zeltros_region_names:agrilat_swamp", 864, 4632, {CIRCLE, 1700}, NAMEDREGION},
	{"@zeltros_region_names:otreyu_island", -5472, -6272, {CIRCLE, 700}, NAMEDREGION},
	{"zeltros_city_easy_newbie", -450, -3550, {RING, 900, 1600}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_keren_easy_newbie"}, 48},
	{"zeltros_city_medium_newbie", -450, -3550, {RING, 1600, 2300}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_keren_medium_newbie"}, 32},
	{"imir_zel_easy_newbie", 4775, 3550, {RING, 450, 1100}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_beachtown_easy_newbie"}, 32},
	{"imir_zel_medium_newbie", 4775, 3550, {RING, 1100, 1800}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_beachtown_medium_newbie"}, 24},
	{"paradise_easy_newbie", -3502, -2150, {RING, 300, 900}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_beachtown_easy_newbie"}, 24},
	{"cinco_lake_easy_newbie", 4146, -1832, {RING, 300, 900}, SPAWNAREA + NOWORLDSPAWNAREA, {"naboo_deeja_easy_newbie"}, 24},
	{"@zeltros_region_names:world_spawner", 0, 0, {RECTANGLE, 0, 0}, SPAWNAREA + WORLDSPAWNAREA, {"zeltros_world"}, 2048},
}
