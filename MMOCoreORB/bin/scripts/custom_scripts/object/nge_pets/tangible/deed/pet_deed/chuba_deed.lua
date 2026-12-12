-- nge_pets (goal 7), written by tools/pets.py: Chuba (level 1 companion)

object_tangible_deed_pet_deed_chuba_deed = object_tangible_deed_pet_deed_shared_chuba_deed:new {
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
	generatedObjectTemplate = "object/mobile/chuba_hue.iff",
	controlDeviceObjectTemplate = "object/intangible/pet/chuba_hue.iff",
	mobileTemplate = "nge_pet_chuba",
}

ObjectTemplates:addTemplate(object_tangible_deed_pet_deed_chuba_deed, "object/tangible/deed/pet_deed/chuba_deed.iff")
