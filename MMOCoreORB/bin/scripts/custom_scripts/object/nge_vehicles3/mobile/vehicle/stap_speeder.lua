-- Written by swg tre finish (nge_vehicles3); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_stap_speeder = object_mobile_vehicle_shared_stap_speeder:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_stap_speeder, "object/mobile/vehicle/stap_speeder.iff")
