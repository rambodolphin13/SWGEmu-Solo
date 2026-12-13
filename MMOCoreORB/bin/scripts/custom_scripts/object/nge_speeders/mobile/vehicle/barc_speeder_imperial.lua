-- Written by swg tre finish (nge_speeders); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_barc_speeder_imperial = object_mobile_vehicle_shared_barc_speeder_imperial:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_barc_speeder_imperial, "object/mobile/vehicle/barc_speeder_imperial.iff")
