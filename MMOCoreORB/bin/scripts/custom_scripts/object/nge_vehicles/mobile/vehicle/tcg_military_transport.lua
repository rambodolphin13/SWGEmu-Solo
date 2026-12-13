-- Written by swg tre finish (nge_vehicles); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_tcg_military_transport = object_mobile_vehicle_shared_tcg_military_transport:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_tcg_military_transport, "object/mobile/vehicle/tcg_military_transport.iff")
