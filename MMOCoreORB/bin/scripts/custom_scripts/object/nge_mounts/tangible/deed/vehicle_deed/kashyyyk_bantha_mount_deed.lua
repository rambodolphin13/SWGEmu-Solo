-- Written by swg tre finish (nge_mounts); body from map object/tangible/deed/vehicle_deed/speederbike_swoop_deed.iff

object_tangible_deed_vehicle_deed_kashyyyk_bantha_mount_deed = object_tangible_deed_vehicle_deed_shared_kashyyyk_bantha_mount_deed:new {
	templateType = VEHICLEDEED,

	controlDeviceObjectTemplate = "object/intangible/vehicle/kashyyyk_bantha_mount_pcd.iff",
	generatedObjectTemplate = "object/mobile/vehicle/kashyyyk_bantha_mount.iff",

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

ObjectTemplates:addTemplate(object_tangible_deed_vehicle_deed_kashyyyk_bantha_mount_deed, "object/tangible/deed/vehicle_deed/kashyyyk_bantha_mount_deed.iff")
