-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/yt1300_deed.iff

object_tangible_ship_crafted_chassis_yt2400_deed = object_tangible_ship_crafted_chassis_shared_yt2400_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 2, --POBSHIP,
	shipControlDevice = "object/intangible/ship/yt2400_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_yt2400.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_yt2400_deed, "object/tangible/ship/crafted/chassis/yt2400_deed.iff")
