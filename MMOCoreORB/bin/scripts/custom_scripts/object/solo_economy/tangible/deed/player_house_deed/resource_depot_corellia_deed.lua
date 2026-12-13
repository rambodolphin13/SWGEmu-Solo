-- Written by swg tre finish (resource_depot); body from base object/tangible/deed/city_deed/garage_corellia_deed.iff

object_tangible_deed_player_house_deed_resource_depot_corellia_deed = object_tangible_deed_player_house_deed_shared_resource_depot_corellia_deed:new {
	templateType = STRUCTUREDEED,
	placeStructureComponent = "PlaceStructureComponent",
	gameObjectType = 8388609,
	generatedObjectTemplate = "object/building/player/player_resource_depot_corellia_style_01.iff",

	numberExperimentalProperties = {1, 1, 1},
	experimentalProperties = {"XX", "XX", "DR"},
	experimentalWeights = {1, 1, 1},
	experimentalGroupTitles = {"null", "null", "exp_durability"},
	experimentalSubGroupTitles = {"null", "null", "hitpoints"},
	experimentalMin = {0, 0, 35000},
	experimentalMax = {0, 0, 75000},
	experimentalPrecision = {0, 0, 0},
	experimentalCombineType = {0, 0, 4},
}

ObjectTemplates:addTemplate(object_tangible_deed_player_house_deed_resource_depot_corellia_deed, "object/tangible/deed/player_house_deed/resource_depot_corellia_deed.iff")
