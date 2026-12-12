-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/decimator_deed.iff

object_tangible_ship_crafted_chassis_corellian_corvette_deed = object_tangible_ship_crafted_chassis_shared_corellian_corvette_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 2, --POBSHIP,
	shipControlDevice = "object/intangible/ship/corellian_corvette_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_corellian_corvette.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_corellian_corvette_deed, "object/tangible/ship/crafted/chassis/corellian_corvette_deed.iff")
