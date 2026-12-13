-- Written by swg tre finish (nge_ships); body from stock z95_deed (ships.py)

object_tangible_ship_crafted_chassis_snow_speeder_s01_deed = object_tangible_ship_crafted_chassis_shared_snow_speeder_s01_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/snow_speeder_s01_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_snow_speeder_s01.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_snow_speeder_s01_deed, "object/tangible/ship/crafted/chassis/snow_speeder_s01_deed.iff")
