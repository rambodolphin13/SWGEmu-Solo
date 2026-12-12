-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/decimator_deed.iff

object_tangible_ship_crafted_chassis_star_destroyer_deed = object_tangible_ship_crafted_chassis_shared_star_destroyer_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 2, --POBSHIP,
	shipControlDevice = "object/intangible/ship/star_destroyer_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_star_destroyer.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_star_destroyer_deed, "object/tangible/ship/crafted/chassis/star_destroyer_deed.iff")
