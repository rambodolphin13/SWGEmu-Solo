-- Solo (goal 7): travel services on NGE planets that have no starport building (docs/planets/MUSTAFAR.md).
-- A PlanetTravelPoint only works once a shuttle with ShuttleZoneComponent (object/mobile/player_transport.iff)
-- stands within 128 m of it: the shuttle's zone component attaches it and schedules landings. The ticket
-- collector takes the ticket; the terminal sells them. Pattern from SWG Ghosts' custom_planet_travel_services.lua.
-- Kashyyyk needs nothing here: the Kachirho starport's server template carries its own child objects.

NgePlanetsTravel = ScreenPlay:new {
	numberOfActs = 1,
	screenplayName = "NgePlanetsTravel",

	-- planet, x, z (height), y, heading of the shuttle (degrees). Mustafar (SWG-121, 12-16): on the Mensix deck at
	-- z 222.4, in the facility's outside walkable floor (r0 .flr) that the client walks on and, since SWG-121, the
	-- server's floor test too. The 12-11 point (-2480, 1656, z 241) was only on the render mesh: no client floor.
	services = {
		{"mustafar", -2514, 222.4, 1612, 0},
	},
}

registerScreenPlay("NgePlanetsTravel", true)

function NgePlanetsTravel:start()
	for i = 1, #self.services do
		local s = self.services[i]
		local planet, x, z, y = s[1], s[2], s[3], s[4]

		if isZoneEnabled(planet) then
			spawnSceneObject(planet, "object/mobile/player_transport.iff", x + 12, z, y, 0, math.rad(s[5]))
			spawnSceneObject(planet, "object/tangible/travel/ticket_collector/ticket_collector.iff", x + 3, z, y - 3, 0, 0)
			spawnSceneObject(planet, "object/tangible/terminal/terminal_travel.iff", x - 3, z, y - 3, 0, 0)
		end
	end
end
