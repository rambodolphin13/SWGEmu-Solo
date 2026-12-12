-- nge_structures (goal 7), written by tools/bodies.py

object_building_player_city_city_imperial_fountain = object_building_player_city_shared_city_imperial_fountain:new {
	lotSize = 0,
	baseMaintenanceRate = 0,
	allowedZones = {"corellia", "dantooine", "lok", "naboo", "rori", "talus", "tatooine"},
	length = 3,
	width = 3,
	cityRankRequired = 1,
	cityMaintenanceBase = 10000,
	abilityRequired = "place_small_garden",
	groundZoneComponent = "StructureZoneComponent",
	dataObjectComponent = "DecorationDataComponent",
	childObjects = {
		{templateFile = "object/tangible/terminal/terminal_player_structure_nosnap_mini.iff", x = 2.5, z = 1, y = -2.5, ox = 0, oy = 1, oz = 0, ow = 0, cellid = -1, containmentType = -1}
	}
}

ObjectTemplates:addTemplate(object_building_player_city_city_imperial_fountain, "object/building/player/city/city_imperial_fountain.iff")
