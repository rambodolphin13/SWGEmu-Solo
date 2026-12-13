-- Written by swg tre finish (nge_vehicles3); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_tcg_hk47_jetpack = object_mobile_vehicle_shared_tcg_hk47_jetpack:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_tcg_hk47_jetpack, "object/mobile/vehicle/tcg_hk47_jetpack.iff")
