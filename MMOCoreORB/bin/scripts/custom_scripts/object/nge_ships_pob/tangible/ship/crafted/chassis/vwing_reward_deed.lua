-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/awing_deed.iff

object_tangible_ship_crafted_chassis_vwing_reward_deed = object_tangible_ship_crafted_chassis_shared_vwing_reward_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/vwing_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_vwing.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_vwing_reward_deed, "object/tangible/ship/crafted/chassis/vwing_reward_deed.iff")
