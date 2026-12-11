-- Solo (goal 7): regions of the Kashyyyk instance zone kashyyyk_pob_dungeons (POB dungeons (Myyydril Caverns, Avatar Platform)). docs/planets/KASHYYYK.md.
-- No building anywhere and no spawn areas: the few creatures are placed by kashyyyk_instances.lua.
require("scripts.managers.planet.regions")

kashyyyk_pob_dungeons_regions = {
	{"kashyyyk_pob_dungeons_all", -8192, -8192, {RECTANGLE, 8192, 8192}, NOSPAWNAREA + NOBUILDZONEAREA},
}
