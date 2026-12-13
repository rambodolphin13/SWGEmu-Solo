-- Written by swg tre finish (nge_decor); body from like object/tangible/furniture/cheap/armoire_s01.iff (other choices: 3)

object_tangible_furniture_efol_armoire_efol = object_tangible_furniture_efol_shared_armoire_efol:new {
	numberExperimentalProperties = {1, 1, 1, 2},
	experimentalProperties = {"XX", "XX", "XX", "DR", "OQ"},
	experimentalWeights = {1, 1, 1, 1, 1},
	experimentalGroupTitles = {"null", "null", "null", "exp_quality"},
	experimentalSubGroupTitles = {"null", "null", "hitpoints", "quality"},
	experimentalMin = {0, 0, 1000, 1},
	experimentalMax = {0, 0, 1000, 100},
	experimentalPrecision = {0, 0, 0, 0},
	experimentalCombineType = {0, 0, 4, 1},
}

ObjectTemplates:addTemplate(object_tangible_furniture_efol_armoire_efol, "object/tangible/furniture/efol/armoire_efol.iff")
