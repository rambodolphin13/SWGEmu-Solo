-- Passenger seat 1 of the X-34 landspeeder (goal 7; SWGEmu-Solo VehiclePassengers.h). An invisible vehicle the
-- passenger rides; the server makes it when someone boards and destroys it when they get off (never saved).

object_mobile_vehicle_passenger_seat_landspeeder_x34_1 = object_mobile_vehicle_shared_passenger_seat_landspeeder_x34_1:new {
	templateType = VEHICLE,
	decayRate = 0,
	decayCycle = 0
}

ObjectTemplates:addTemplate(object_mobile_vehicle_passenger_seat_landspeeder_x34_1, "object/mobile/vehicle/passenger_seat_landspeeder_x34_1.iff")
