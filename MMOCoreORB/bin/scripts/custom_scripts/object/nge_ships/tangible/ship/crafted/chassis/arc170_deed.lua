-- Written by swg tre finish (nge_ships); body from stock ywing_deed (ships.py)

object_tangible_ship_crafted_chassis_arc170_deed = object_tangible_ship_crafted_chassis_shared_arc170_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/arc170_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_arc170.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_arc170_deed, "object/tangible/ship/crafted/chassis/arc170_deed.iff")
