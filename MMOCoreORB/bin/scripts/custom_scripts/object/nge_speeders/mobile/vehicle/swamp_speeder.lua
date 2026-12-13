-- Written by swg tre finish (nge_speeders); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_swamp_speeder = object_mobile_vehicle_shared_swamp_speeder:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_swamp_speeder, "object/mobile/vehicle/swamp_speeder.iff")
