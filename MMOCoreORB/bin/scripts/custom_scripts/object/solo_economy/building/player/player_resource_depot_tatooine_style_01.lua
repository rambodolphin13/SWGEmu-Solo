-- Written by swg tre finish (resource_depot); body from base object/building/player/player_garage_tatooine_style_01.iff

object_building_player_player_resource_depot_tatooine_style_01 = object_building_player_shared_player_resource_depot_tatooine_style_01:new {
	lotSize = 0,
	-- Solo (goal 24): no upkeep in v1 and no decay, so a depot can never be lost. The deed price is the sink.
	baseMaintenanceRate = 0,
	allowedZones = {"corellia", "dantooine", "dathomir", "endor", "lok", "naboo", "rori", "talus", "tatooine", "yavin4"},
	gameObjectType = 4102,
	groundZoneComponent = "ResourceDepotZoneComponent",
	dataObjectComponent = "ResourceDepotDataComponent",
	length = 5,
	width = 5,
	childObjects = {
		{templateFile = "object/tangible/terminal/terminal_player_structure_nosnap_mini.iff", x = 2.90, z = 1, y = 2, ox = 0, oy = 0, oz = 0, ow = 1, cellid = -1, containmentType = -1}
	}
}

ObjectTemplates:addTemplate(object_building_player_player_resource_depot_tatooine_style_01, "object/building/player/player_resource_depot_tatooine_style_01.iff")
