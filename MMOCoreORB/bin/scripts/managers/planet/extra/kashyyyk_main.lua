-- Solo: Kashyyyk (NGE main zone, Kachirho), ported to pre-CU (goal 7). Loaded by planet_manager.lua (ExtraPlanets).
-- Client files and server object templates: DevKit/mods/kashyyyk. Status: docs/planets/KASHYYYK.md.
-- Static objects come from snapshot/kashyyyk_main.ws (converted from the NGE buildout tables, ids 0xC00000+).
-- The Kachirho starport's server template brings the shuttle, ticket collector and travel terminal.
-- Travel point position as in Stardust 3 (AGPL Core3 fork, levarrishawk/Stardust-3, planet_manager.lua).

kashyyyk_main = {
	-- weather_manager.lua has no kashyyyk_main table yet; weather on would only log a Lua config error.
	weatherEnabled = 0,
	gcwEnabled = 0,

	-- Ship launch from Kachirho goes to space_kashyyyk (docs/planets/SPACE-ZONES.md). Harmless while that space zone is
	-- off: the launch finds no zone and does nothing, as before.
	jtlLaunchPoint = {"space_kashyyyk", -4400, 300, -4300},

	planetTravelPoints = {
		{name = "Kachirho Starport", x = -673, z = 18, y = -152, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 3},
	},

	badgeAreas = {
	},

	navAreas = {
		{"kachirho_starport", -678, -160, 63},
		{"kachirho", -513, -81, 125},
	},

	planetObjects = {
	}
}
