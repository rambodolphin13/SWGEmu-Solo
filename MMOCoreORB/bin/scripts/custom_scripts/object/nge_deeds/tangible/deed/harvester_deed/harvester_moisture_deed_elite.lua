-- Solo (goal 7, nge_deeds): elite moisture harvester deed: extraction 5-10, hopper 150-250k (heavy: 3-7, 100-150k)

object_tangible_deed_harvester_deed_harvester_moisture_deed_elite = object_tangible_deed_harvester_deed_shared_harvester_moisture_deed_elite:new {
	templateType = STRUCTUREDEED,
	placeStructureComponent = "PlaceStructureComponent",
	generatedObjectTemplate = "object/installation/mining_liquid/mining_liquid_moisture_harvester_elite.iff",
	numberExperimentalProperties = {1, 1, 3, 2, 1},
	experimentalProperties = {"XX", "XX", "HR", "SR", "UT", "MA", "UT", "XX"},
	experimentalWeights = {1, 1, 1, 1, 2, 1, 2, 1},
	experimentalGroupTitles = {"null", "null", "expEffeciency", "expStorage", "null"},
	experimentalSubGroupTitles = {"null", "null", "extractrate", "hoppersize", "hitpoints"},
	experimentalMin = {0, 0, 5, 150000, 1000},
	experimentalMax = {0, 0, 10, 250000, 1000},
	experimentalPrecision = {0, 0, 0, 0, 0},
	experimentalCombineType = {0, 0, 1, 1, 4},
}

ObjectTemplates:addTemplate(object_tangible_deed_harvester_deed_harvester_moisture_deed_elite, "object/tangible/deed/harvester_deed/harvester_moisture_deed_elite.iff")
