-- Solo (goal 7): space_kashyyyk, the NGE Kashyyyk space zone on the pre-CU JTL client. Off until space_kashyyyk is in
-- SpaceZonesEnabled and DevKit/mods/space_kashyyyk is installed on client and server (docs/planets/SPACE-ZONES.md).
-- No spawn areas yet: the NGE Kashyyyk ships (Trandoshan slavers, Imperial picket) have no pre-CU ship templates.

--[[ Space Region Definitions
For SPHERE and CUBOID: x, z, y are the center point.

SPHERE Examples:
{"regionName", x, z, y, {SPHERE, radius}, type},
{"regionName", x, z, y, {SPHERE, radius}, SPACESPAWNAREA, {"spawnGroup1", "spawnGroup2"}, maxSpawnLimit}

CUBOID Examples:
{"regionName", x, z, y, {CUBOID, length, width, height}, type},
{"regionName", x, z, y, {CUBOID, length, width, height}, SPACESPAWNAREA, {"spawnGroup1", "spawnGroup2"}, maxSpawnLimit}
]]

require("scripts.managers.space.regions.regions")

space_kashyyyk_regions = {
}
