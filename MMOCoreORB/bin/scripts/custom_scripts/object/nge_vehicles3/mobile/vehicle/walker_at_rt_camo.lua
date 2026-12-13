-- Written by swg tre finish (nge_vehicles3); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_walker_at_rt_camo = object_mobile_vehicle_shared_walker_at_rt_camo:new {
	templateType = VEHICLE,
	gameObjectType = 65536, -- NGE's vehicle type: Core3 builds a VehicleObject; the client template says creature so
	                         -- the client draws and animates the walker's own model (nge_vehicles README)
	optionsBitmask = 4096, -- 0x1000: the client's mount flag (trained creature mounts carry it)
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_walker_at_rt_camo, "object/mobile/vehicle/walker_at_rt_camo.iff")
