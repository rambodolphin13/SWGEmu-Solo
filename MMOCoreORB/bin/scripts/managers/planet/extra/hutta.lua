-- Solo: Nal Hutta (zone "hutta"; client files from the MTG library, DevKit/mods/hutta). Loaded by planet_manager.lua
-- (ExtraPlanets). Status and install steps: docs/planets/NAL-HUTTA.md.
-- One port in snapshot/hutta.ws: Bilbousa's Tatooine-style starport (-767,1795). The point is where the stock
-- Tatooine starports put theirs (Mos Eisley, Bestine and Mos Espa: 21.0, 18.7 in the building's frame); Stardust 3
-- (AGPL Core3 fork) has it 7 m away. Its badge area (hutta_jiguuna) has no badge in our table, so it is left out.

hutta = {
	weatherEnabled = 1,
	gcwEnabled = 1,

	planetTravelPoints = {
		{name = "Bilbousa Starport", x = -788.0, z = 80, y = 1776.3, interplanetaryTravelAllowed = 1, incomingTravelAllowed = 1, landingRange = 6},
	},

	badgeAreas = {
	},

	navAreas = {
	},

	planetObjects = {
	}
}
