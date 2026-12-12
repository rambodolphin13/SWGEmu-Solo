-- nge_structures (goal 7), written by tools/bodies.py

object_tangible_deed_player_house_deed_barn_deed = object_tangible_deed_player_house_deed_shared_barn_deed:new {
	templateType = STRUCTUREDEED,
	placeStructureComponent = "PlaceStructureComponent",
	gameObjectType = 8388609,
	generatedObjectTemplate = "object/building/player/city/barn_no_planet_restriction.iff",

	numberExperimentalProperties = {1, 1, 1},
	experimentalProperties = {"XX", "XX", "DR"},
	experimentalWeights = {1, 1, 1},
	experimentalGroupTitles = {"null", "null", "exp_durability"},
	experimentalSubGroupTitles = {"null", "null", "hitpoints"},
	experimentalMin = {0, 0, 21000},
	experimentalMax = {0, 0, 39000},
	experimentalPrecision = {0, 0, 0},
	experimentalCombineType = {0, 0, 4},
}

ObjectTemplates:addTemplate(object_tangible_deed_player_house_deed_barn_deed, "object/tangible/deed/player_house_deed/barn_deed.iff")
