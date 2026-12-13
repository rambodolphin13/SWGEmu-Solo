-- Written by swg tre finish (nge_vehicles); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_mechno_chair = object_mobile_vehicle_shared_mechno_chair:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_mechno_chair, "object/mobile/vehicle/mechno_chair.iff")
