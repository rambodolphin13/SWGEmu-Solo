-- Solo (goal 7): regions of the Kashyyyk instance zone kashyyyk_north_dungeons (north dungeons (Blackscale slave camp, the Arena)). docs/planets/KASHYYYK.md.
-- No building anywhere and no spawn areas: the few creatures are placed by kashyyyk_instances.lua.
require("scripts.managers.planet.regions")

kashyyyk_north_dungeons_regions = {
	{"kashyyyk_north_dungeons_all", -8192, -8192, {RECTANGLE, 8192, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},
}
