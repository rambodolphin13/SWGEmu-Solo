-- Written by swg tre finish (nge_ships); body from stock awing_deed (ships.py)

object_tangible_ship_crafted_chassis_jedi_starfighter_deed = object_tangible_ship_crafted_chassis_shared_jedi_starfighter_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/jedi_starfighter_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_jedi_starfighter.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_jedi_starfighter_deed, "object/tangible/ship/crafted/chassis/jedi_starfighter_deed.iff")
