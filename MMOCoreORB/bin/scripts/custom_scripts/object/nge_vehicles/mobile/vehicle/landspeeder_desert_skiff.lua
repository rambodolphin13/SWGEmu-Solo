-- Written by swg tre finish (nge_vehicles); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_landspeeder_desert_skiff = object_mobile_vehicle_shared_landspeeder_desert_skiff:new {
	templateType = VEHICLE,
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_landspeeder_desert_skiff, "object/mobile/vehicle/landspeeder_desert_skiff.iff")
