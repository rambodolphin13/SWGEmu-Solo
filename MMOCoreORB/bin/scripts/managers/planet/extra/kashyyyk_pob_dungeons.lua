-- Solo (goal 7): Kashyyyk instance zone kashyyyk_pob_dungeons (POB dungeons (Myyydril Caverns, Avatar Platform)), one NGE instance area as its own zone.
-- Off unless "kashyyyk_pob_dungeons" is in ZonesEnabled and ExtraPlanets (docs/planets/KASHYYYK.md, "Instance zones").
-- Terrain and snapshot/kashyyyk_pob_dungeons.ws are in DevKit/mods/kashyyyk (kashyyyk.tre); snapshot ids from 0xC50000.
-- Way in and out: Myyydril Caverns door in the Dead Forest; custom_scripts/screenplays/planets/kashyyyk_instances.lua. No shuttle, no travel point.

kashyyyk_pob_dungeons = {
	-- weather_manager.lua has no table for this zone; weather on would only log a Lua config error.
	weatherEnabled = 0,
	gcwEnabled = 0,
	-- the floor test from the sky stops at the wroshyr tree canopy (80-130 m up); floors higher than this over the
	-- terrain are skipped (PlanetManager.idl, floorMaxAboveGround). Arrivals and spawns use getWorldFloor.
	floorMaxAboveGround = 60,

	planetTravelPoints = {
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
	}
}
