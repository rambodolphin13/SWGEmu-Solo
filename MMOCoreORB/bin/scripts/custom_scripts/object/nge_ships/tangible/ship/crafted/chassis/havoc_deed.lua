-- Written by swg tre finish (nge_ships); body from stock firespray_deed (ships.py)

object_tangible_ship_crafted_chassis_havoc_deed = object_tangible_ship_crafted_chassis_shared_havoc_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/havoc_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_havoc.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_havoc_deed, "object/tangible/ship/crafted/chassis/havoc_deed.iff")
