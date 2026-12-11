-- Solo: Zeltros, a custom planet (pack by the SWG community, client files in DevKit/mods/zeltros).
-- Loaded by planet_manager.lua (ExtraPlanets). Status and install steps: docs/planets/ZELTROS.md.
-- Each travel point sits by a port building in snapshot/zeltros.ws; the building's child objects
-- (shuttle, ticket collector, travel terminal) come from its server template, as on the stock planets.

zeltros = {
	weatherEnabled = 1,
	gcwEnabled = 1,

	planetTravelPoints = {
		{name = "Zeltros City Starport", x = 167, z = 20, y = -3579, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 6},
		{name = "Zeltros City Shuttleport", x = -874, z = 20, y = -3254, interplanetaryTravelAllowed = 0, incomingTravelAllowed = 1, landingRange = 3},
		{name = "Paradise Beach", x = -3341, z = 10, y = -2115, interplanetaryTravelAllowed = 0, incomingTravelAllowed = 1, landingRange = 3},
		{name = "Cinco Lake", x = 4159, z = 5.7, y = -1843, interplanetaryTravelAllowed = 0, incomingTravelAllowed = 1, landingRange = 3},
		{name = "Imir Zel", x = 4840, z = 20, y = 3580, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 6},
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
		{templateFile = "object/tangible/terminal/terminal_character_builder.iff", ox = 0, oy = 0.707107, oz = 0, ow = 0.707107, x = 90, z = 20, y = -3604, parentid = 0},
		{templateFile = "object/tangible/terminal/terminal_character_builder.iff", ox = 0, oy = 0.707107, oz = 0, ow = 0.707107, x = 4849, z = 20, y = 3580, parentid = 0}
	}
}
