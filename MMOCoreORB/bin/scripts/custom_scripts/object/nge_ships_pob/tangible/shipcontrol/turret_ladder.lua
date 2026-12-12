-- Written by swg tre finish (nge_ships_pob); body from map object/tangible/shipcontrol/turretcontrol_falcon.iff

object_tangible_shipcontrol_turret_ladder = object_tangible_shipcontrol_shared_turret_ladder:new {
	objectMenuComponent = "ShipTurretMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_turret_ladder, "object/tangible/shipcontrol/turret_ladder.iff")
