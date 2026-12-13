-- Written by swg tre finish (nge_ships); body from stock xwing_deed (ships.py)

object_tangible_ship_crafted_chassis_advanced_xwing_deed = object_tangible_ship_crafted_chassis_shared_advanced_xwing_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/advanced_xwing_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_advanced_xwing.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_advanced_xwing_deed, "object/tangible/ship/crafted/chassis/advanced_xwing_deed.iff")
