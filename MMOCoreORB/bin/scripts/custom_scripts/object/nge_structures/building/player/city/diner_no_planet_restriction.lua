-- nge_structures (goal 7), written by tools/bodies.py

object_building_player_city_diner_no_planet_restriction = object_building_player_city_shared_diner_no_planet_restriction:new {
	lotSize = 2,
	baseMaintenanceRate = 10,
	allowedZones = {"corellia", "dantooine", "lok", "naboo", "rori", "talus", "tatooine"},
	publicStructure = 0,
	skillMods = {
		{"private_medical_rating", 100},
		{"private_buff_mind", 100},
		{"private_med_battle_fatigue", 5},
		{"private_safe_logout", 1}
	},
	childObjects = {
		{templateFile = "object/tangible/terminal/terminal_player_structure.iff", x = 4.0, z = 0.1, y = 4.0, ox = 0, oy = 1, oz = 0, ow = 0, cellid = 1, containmentType = -1},
		{templateFile = "object/tangible/sign/player/house_address.iff", x = 7.3, z = 2.5, y = 4.97, ox = 0, oy = 1, oz = 0, ow = 0, cellid = -1, containmentType = -1}
	},
	constructionMarker = "object/building/player/construction/construction_player_diner.iff",
	length = 5,
	width = 7
}

ObjectTemplates:addTemplate(object_building_player_city_diner_no_planet_restriction, "object/building/player/city/diner_no_planet_restriction.iff")
