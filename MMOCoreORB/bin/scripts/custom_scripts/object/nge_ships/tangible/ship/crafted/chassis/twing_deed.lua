-- Written by swg tre finish (nge_ships); body from stock awing_deed (ships.py)

object_tangible_ship_crafted_chassis_twing_deed = object_tangible_ship_crafted_chassis_shared_twing_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/twing_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_twing.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_twing_deed, "object/tangible/ship/crafted/chassis/twing_deed.iff")
