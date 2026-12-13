-- Written by swg tre finish (nge_vehicles3); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_fg_8t8_podracer = object_mobile_vehicle_shared_fg_8t8_podracer:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_fg_8t8_podracer, "object/mobile/vehicle/fg_8t8_podracer.iff")
