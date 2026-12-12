-- Solo (goal 7, nge_deeds): geothermal generator deed: extraction 6-14, hopper 75-125k (solar 6-15/50-75k, fusion 6-12/100-150k)

object_tangible_deed_generator_deed_generator_geothermal_deed = object_tangible_deed_generator_deed_shared_generator_geothermal_deed:new {
	templateType = STRUCTUREDEED,
	placeStructureComponent = "PlaceStructureComponent",
	generatedObjectTemplate = "object/installation/generators/power_generator_geothermal_style_1.iff",
	numberExperimentalProperties = {1, 1, 3, 2, 1},
	experimentalProperties = {"XX", "XX", "HR", "SR", "UT", "MA", "UT", "XX"},
	experimentalWeights = {1, 1, 1, 1, 2, 1, 2, 1},
	experimentalGroupTitles = {"null", "null", "expEffeciency", "expStorage", "null"},
	experimentalSubGroupTitles = {"null", "null", "extractrate", "hoppersize", "hitpoints"},
	experimentalMin = {0, 0, 6, 75000, 1000},
	experimentalMax = {0, 0, 14, 125000, 1000},
	experimentalPrecision = {0, 0, 0, 0, 0},
	experimentalCombineType = {0, 0, 1, 1, 4},
}

ObjectTemplates:addTemplate(object_tangible_deed_generator_deed_generator_geothermal_deed, "object/tangible/deed/generator_deed/generator_geothermal_deed.iff")
