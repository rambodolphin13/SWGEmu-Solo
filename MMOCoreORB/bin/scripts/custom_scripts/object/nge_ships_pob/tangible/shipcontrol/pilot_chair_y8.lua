-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/shipcontrol/pilot_chair.iff

object_tangible_shipcontrol_pilot_chair_y8 = object_tangible_shipcontrol_shared_pilot_chair_y8:new {
	objectMenuComponent = "PilotSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_pilot_chair_y8, "object/tangible/shipcontrol/pilot_chair_y8.iff")
