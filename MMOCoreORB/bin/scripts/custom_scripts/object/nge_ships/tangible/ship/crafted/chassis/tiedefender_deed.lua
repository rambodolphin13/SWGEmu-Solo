-- Written by swg tre finish (nge_ships); body from stock tieadvanced_deed (ships.py)

object_tangible_ship_crafted_chassis_tiedefender_deed = object_tangible_ship_crafted_chassis_shared_tiedefender_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/tiedefender_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_tiedefender.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_tiedefender_deed, "object/tangible/ship/crafted/chassis/tiedefender_deed.iff")
