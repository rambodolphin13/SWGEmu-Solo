-- Written by swg tre finish (nge_vehicles); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_grievous_wheel_bike = object_mobile_vehicle_shared_grievous_wheel_bike:new {
	templateType = VEHICLE,
	gameObjectType = 65536, -- NGE's vehicle type: Core3 builds a VehicleObject; the client template says creature so
	                         -- the client draws and animates the walker's own model (nge_vehicles README)
	optionsBitmask = 4096, -- 0x1000: the client's mount flag (trained creature mounts carry it)
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_grievous_wheel_bike, "object/mobile/vehicle/grievous_wheel_bike.iff")
