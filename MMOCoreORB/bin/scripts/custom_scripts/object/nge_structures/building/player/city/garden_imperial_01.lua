-- nge_structures (goal 7), written by tools/bodies.py

object_building_player_city_garden_imperial_01 = object_building_player_city_shared_garden_imperial_01:new {
	lotSize = 0,
	baseMaintenanceRate = 0,
	allowedZones = {"corellia", "dantooine", "lok", "naboo", "rori", "talus", "tatooine"},
	length = 5,
	width = 5,
	cityRankRequired = 2,
	cityMaintenanceBase = 20000,
	abilityRequired = "place_medium_garden",
	groundZoneComponent = "StructureZoneComponent",
	dataObjectComponent = "DecorationDataComponent",
	childObjects = {
		{templateFile = "object/tangible/terminal/terminal_player_structure_nosnap_mini.iff", x = 6.5, z = 1, y = -6.5, ox = 0, oy = 1, oz = 0, ow = 0, cellid = -1, containmentType = -1}
	}
}

ObjectTemplates:addTemplate(object_building_player_city_garden_imperial_01, "object/building/player/city/garden_imperial_01.iff")
