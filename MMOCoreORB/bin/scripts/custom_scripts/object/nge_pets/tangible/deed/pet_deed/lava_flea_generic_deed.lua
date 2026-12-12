-- nge_pets (goal 7), written by tools/pets.py: Lava Flea (level 1 companion)

object_tangible_deed_pet_deed_lava_flea_generic_deed = object_tangible_deed_pet_deed_shared_lava_flea_generic_deed:new {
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
	generatedObjectTemplate = "object/mobile/som/lava_flea.iff",
	controlDeviceObjectTemplate = "object/intangible/pet/lava_flea.iff",
	mobileTemplate = "nge_pet_lava_flea",
}

ObjectTemplates:addTemplate(object_tangible_deed_pet_deed_lava_flea_generic_deed, "object/tangible/deed/pet_deed/lava_flea_generic_deed.iff")
