-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/shipcontrol/shipoperations_falcon.iff

object_tangible_shipcontrol_shipoperations_y8 = object_tangible_shipcontrol_shared_shipoperations_y8:new {
	objectMenuComponent = "ShipOperationsMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_shipoperations_y8, "object/tangible/shipcontrol/shipoperations_y8.iff")
