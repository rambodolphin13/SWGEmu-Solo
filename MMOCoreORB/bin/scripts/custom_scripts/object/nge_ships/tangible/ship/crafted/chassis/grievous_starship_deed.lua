-- Written by swg tre finish (nge_ships); body from stock blacksun_heavy_s01_deed (ships.py)

object_tangible_ship_crafted_chassis_grievous_starship_deed = object_tangible_ship_crafted_chassis_shared_grievous_starship_deed:new {
	templateType = SHIPDEED,
	gameObjectType = 8388617,

	shipType = 1, --FIGHTERSHIP,
	shipControlDevice = "object/intangible/ship/grievous_starship_pcd.iff",
	generatedObjectTemplate = "object/ship/player/player_grievous_starship.iff",
}

ObjectTemplates:addTemplate(object_tangible_ship_crafted_chassis_grievous_starship_deed, "object/tangible/ship/crafted/chassis/grievous_starship_deed.iff")
