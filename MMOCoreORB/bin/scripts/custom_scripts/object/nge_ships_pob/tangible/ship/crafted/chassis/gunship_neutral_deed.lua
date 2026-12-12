-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/ship/crafted/chassis/decimator_deed.iff

object_tangible_ship_crafted_chassis_gunship_neutral_deed = object_tangible_ship_crafted_chassis_shared_gunship_neutral_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 2, --POBSHIP,
	shipControlDevice = "object/intangible/ship/gunship_neutral_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_gunship_neutral.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_gunship_neutral_deed, "object/tangible/ship/crafted/chassis/gunship_neutral_deed.iff")
