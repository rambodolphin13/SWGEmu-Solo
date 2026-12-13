-- Written by swg tre finish (barc_speeder); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_barc_speeder = object_mobile_vehicle_shared_barc_speeder:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_barc_speeder, "object/mobile/vehicle/barc_speeder.iff")
