-- Written by swg tre finish (nge_tcg_mounts2); body from map object/mobile/vehicle/speederbike_swoop.iff

object_mobile_vehicle_armored_tauntaun_mount = object_mobile_vehicle_shared_armored_tauntaun_mount:new {
	templateType = VEHICLE,
	gameObjectType = 65536, -- a vehicle to Core3; the client template says creature so the client
	                         -- draws and animates the creature (tools/mounts.py)
	optionsBitmask = 4096, -- 0x1000: the client's mount flag (trained creature mounts carry it)
	decayRate = 50, -- Damage tick per decay cycle
	decayCycle = 600 -- Time in seconds per cycle
}

ObjectTemplates:addTemplate(object_mobile_vehicle_armored_tauntaun_mount, "object/mobile/vehicle/armored_tauntaun_mount.iff")
