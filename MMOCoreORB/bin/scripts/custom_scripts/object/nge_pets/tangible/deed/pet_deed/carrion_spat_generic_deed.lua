-- nge_pets (goal 7), written by tools/pets.py: Carrion Spat (level 1 companion)

object_tangible_deed_pet_deed_carrion_spat_generic_deed = object_tangible_deed_pet_deed_shared_carrion_spat_generic_deed:new {
	templateType = PETDEED,
	numberExperimentalProperties = {1, 1},
	experimentalProperties = {"XX", "XX"},
	experimentalWeights = {1, 1},
	experimentalGroupTitles = {"null", "null"},
	experimentalSubGroupTitles = {"null", "null"},
	experimentalMin = {0, 0},
	experimentalMax = {0, 0},
	experimentalPrecision = {0, 0},
	experimentalCombineType = {0, 0},
	generatedObjectTemplate = "mobile/pet/carrion_spat_be.iff",
	controlDeviceObjectTemplate = "object/intangible/pet/carrion_spat_hue.iff",
	mobileTemplate = "carrion_spat_be",
}

ObjectTemplates:addTemplate(object_tangible_deed_pet_deed_carrion_spat_generic_deed, "object/tangible/deed/pet_deed/carrion_spat_generic_deed.iff")
