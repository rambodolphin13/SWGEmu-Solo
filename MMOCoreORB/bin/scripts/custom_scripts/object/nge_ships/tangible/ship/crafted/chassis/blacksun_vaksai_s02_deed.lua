-- Written by swg tre finish (nge_ships); body from stock blacksun_medium_s02_deed (ships.py)

object_tangible_ship_crafted_chassis_blacksun_vaksai_s02_deed = object_tangible_ship_crafted_chassis_shared_blacksun_vaksai_s02_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/blacksun_vaksai_s02_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_blacksun_vaksai_s02.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_blacksun_vaksai_s02_deed, "object/tangible/ship/crafted/chassis/blacksun_vaksai_s02_deed.iff")
