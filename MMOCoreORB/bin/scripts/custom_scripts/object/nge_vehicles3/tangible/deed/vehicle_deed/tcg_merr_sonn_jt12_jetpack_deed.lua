-- Written by swg tre finish (nge_vehicles3); body from map object/tangible/deed/vehicle_deed/speederbike_swoop_deed.iff

object_tangible_deed_vehicle_deed_tcg_merr_sonn_jt12_jetpack_deed = object_tangible_deed_vehicle_deed_shared_tcg_merr_sonn_jt12_jetpack_deed:new {
	templateType = VEHICLEDEED,

	controlDeviceObjectTemplate = "object/intangible/vehicle/tcg_merr_sonn_jt12_jetpack_pcd.iff",
	generatedObjectTemplate = "object/mobile/vehicle/tcg_merr_sonn_jt12_jetpack.iff",

	numberExperimentalProperties = {1, 1, 1},
	experimentalProperties = {"XX", "XX", "SR"},
	experimentalWeights = {1, 1, 1},
	experimentalGroupTitles = {"null", "null", "exp_durability"},
	experimentalSubGroupTitles = {"null", "null", "hit_points"},
	experimentalMin = {0, 0, 1000},
	experimentalMax = {0, 0, 2500},
	experimentalPrecision = {0, 0, 0},
	experimentalCombineType = {0, 0, 1},
}

ObjectTemplates:addTemplate(object_tangible_deed_vehicle_deed_tcg_merr_sonn_jt12_jetpack_deed, "object/tangible/deed/vehicle_deed/tcg_merr_sonn_jt12_jetpack_deed.iff")
