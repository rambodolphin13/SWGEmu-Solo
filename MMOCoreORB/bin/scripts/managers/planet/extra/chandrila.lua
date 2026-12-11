-- Solo: Chandrila (client files from the MTG library, DevKit/mods/chandrila). Loaded by planet_manager.lua
-- (ExtraPlanets). Status and install steps: docs/planets/CHANDRILA.md.
-- Two ports in snapshot/chandrila.ws: Hanna City's Corellia-style starport (164,-2937) and Nayli Outpost's outpost
-- starport (-5248,281). Each point is where the stock buildings of that kind put theirs (Coronet, Tyrena, Kor Vella
-- and Doaba Guerfel starports; Dantooine's Agro Outpost); Stardust 3 (AGPL Core3 fork) has the same two points
-- within 6 m. Stardust's three badge areas use badge ids our badge table does not have, so they are left out.

chandrila = {
	weatherEnabled = 1,
	gcwEnabled = 1,

	planetTravelPoints = {
		{name = "Hanna City Starport", x = 182.7, z = 6, y = -2958, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 6},
		{name = "Nayli Outpost", x = -5268.6, z = 18.9, y = 263.4, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 3},
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
	}
}
