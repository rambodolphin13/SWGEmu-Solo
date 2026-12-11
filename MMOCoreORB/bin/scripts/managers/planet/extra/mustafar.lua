-- Solo: Mustafar (NGE "Secrets of Mustafar" zone), ported to pre-CU (goal 7). Loaded by planet_manager.lua
-- (ExtraPlanets). Client files and server object templates: DevKit/mods/mustafar. Status: docs/planets/MUSTAFAR.md.
-- Static objects come from snapshot/mustafar.ws (converted from the NGE buildout tables, ids 0xC80000+).
-- Mustafar has no starport building: the shuttle, ticket collector and travel terminal at Mensix are spawned by
-- custom_scripts/screenplays/planets/nge_planets_travel.lua. Point as on SWG Ghosts / Stardust 3 (Mensix landing pad).

mustafar = {
	weatherEnabled = 0,
	gcwEnabled = 0,

	planetTravelPoints = {
		{name = "Mensix Mining Facility", x = -2475, z = 230, y = 1625, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 3},
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
	}
}
