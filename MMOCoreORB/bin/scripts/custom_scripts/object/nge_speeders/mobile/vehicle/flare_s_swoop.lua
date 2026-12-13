-- Written by swg tre finish (nge_speeders); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_flare_s_swoop = object_mobile_vehicle_shared_flare_s_swoop:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_flare_s_swoop, "object/mobile/vehicle/flare_s_swoop.iff")
