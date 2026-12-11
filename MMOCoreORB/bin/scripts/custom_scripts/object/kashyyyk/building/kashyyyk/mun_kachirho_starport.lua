-- Written by swg tre finish (kashyyyk); body from MTG mun_kachirho_starport.lua

object_building_kashyyyk_mun_kachirho_starport = object_building_kashyyyk_shared_mun_kachirho_starport:new {
	gameObjectType = 521,
	planetMapCategory = "starport",
	childObjects = {
		{templateFile = "object/tangible/terminal/terminal_travel.iff", x = -3.12, z = 0.14659503, y = -17.57, ox = 0, oy = 0.707107, oz = 0, ow = -0.707107, cellid = 1, containmentType = -1},
		{templateFile = "object/tangible/travel/ticket_collector/ticket_collector.iff", x = -1, z = 0, y = -10, ox = 0, oy = 0, oz = 0, ow = 1, cellid = -1, containmentType = -1},
		{templateFile = "object/mobile/player_transport.iff", x = 0, z = 7, y = 0, ox = 0, oy = 0.707107, oz = 0, ow = 0.707107, cellid = -1, containmentType = -1}
	}
}

ObjectTemplates:addTemplate(object_building_kashyyyk_mun_kachirho_starport, "object/building/kashyyyk/mun_kachirho_starport.iff")
