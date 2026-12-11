-- Solo (goal 7): regions of the Kashyyyk instance zone kashyyyk_dead_forest (Dead Forest). docs/planets/KASHYYYK.md.
-- No building anywhere and no spawn areas: the few creatures are placed by kashyyyk_instances.lua.
require("scripts.managers.planet.regions")

kashyyyk_dead_forest_regions = {
	{"kashyyyk_dead_forest_all", -8192, -8192, {RECTANGLE, 8192, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},
}
