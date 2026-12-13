-- Written by swg tre finish (nge_ships); body from stock tieinterceptor_deed (ships.py)

object_tangible_ship_crafted_chassis_tieinterceptor_imperial_guard_deed = object_tangible_ship_crafted_chassis_shared_tieinterceptor_imperial_guard_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/tieinterceptor_imperial_guard_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_tieinterceptor_imperial_guard.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_tieinterceptor_imperial_guard_deed, "object/tangible/ship/crafted/chassis/tieinterceptor_imperial_guard_deed.iff")
