-- Solo: Hoth (client files from the MTG library, DevKit/mods/hoth). Loaded by planet_manager.lua (ExtraPlanets).
-- Status and install steps: docs/planets/HOTH.md. One port: the outpost starport at 0,-2000 in snapshot/hoth.ws
-- (its server template brings the shuttle, ticket collector and travel terminal); the point is where the stock
-- outpost starports put theirs (Dantooine's Imperial Outpost has the same rotation). SWG Ghosts calls it
-- "Scavenger Outpost"; the client's region name (hoth_region_names.stf) is "Scavenger Starport".

hoth = {
	weatherEnabled = 1,
	gcwEnabled = 0,

	planetTravelPoints = {
		{name = "Scavenger Starport", x = 20.3, z = 0, y = -1982.2, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 3},
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
	}
}
