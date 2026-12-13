-- Written by swg tre finish (nge_ships); body from stock z95_deed (ships.py)

object_tangible_ship_crafted_chassis_naboo_n1_deed = object_tangible_ship_crafted_chassis_shared_naboo_n1_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/naboo_n1_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_naboo_n1.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_naboo_n1_deed, "object/tangible/ship/crafted/chassis/naboo_n1_deed.iff")
