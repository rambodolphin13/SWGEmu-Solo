-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/yt1300_deed.iff

object_tangible_ship_crafted_chassis_y8_mining_ship_deed = object_tangible_ship_crafted_chassis_shared_y8_mining_ship_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 2, --POBSHIP,
	shipControlDevice = "object/intangible/ship/y8_mining_ship_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_y8_mining_ship.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_y8_mining_ship_deed, "object/tangible/ship/crafted/chassis/y8_mining_ship_deed.iff")
