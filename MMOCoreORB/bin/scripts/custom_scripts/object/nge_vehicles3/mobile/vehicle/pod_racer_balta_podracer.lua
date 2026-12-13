-- Written by swg tre finish (nge_vehicles3); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_pod_racer_balta_podracer = object_mobile_vehicle_shared_pod_racer_balta_podracer:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_pod_racer_balta_podracer, "object/mobile/vehicle/pod_racer_balta_podracer.iff")
