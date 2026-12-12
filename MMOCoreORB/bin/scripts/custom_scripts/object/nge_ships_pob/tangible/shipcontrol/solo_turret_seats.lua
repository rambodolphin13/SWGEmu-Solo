-- Solo (nge_ships_pob): gunner seats 2-7 for multi-crew ships with more than two turrets. Server-only
-- templates on NGE's turret ladder (its slots are ship_gunner2_pob..7_pob); the ladder's own object type
-- is not the turret type, so gameObjectType sets it (SceneObjectType::TURRETACCESSLADDER, 0x2026).
-- SoloTurretSeatMenuComponent reads N from the template name.

object_tangible_shipcontrol_solo_turret_gunner2 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner2, "object/tangible/shipcontrol/solo_turret_gunner2.iff")

object_tangible_shipcontrol_solo_turret_gunner3 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner3, "object/tangible/shipcontrol/solo_turret_gunner3.iff")

object_tangible_shipcontrol_solo_turret_gunner4 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner4, "object/tangible/shipcontrol/solo_turret_gunner4.iff")

object_tangible_shipcontrol_solo_turret_gunner5 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner5, "object/tangible/shipcontrol/solo_turret_gunner5.iff")

object_tangible_shipcontrol_solo_turret_gunner6 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner6, "object/tangible/shipcontrol/solo_turret_gunner6.iff")

object_tangible_shipcontrol_solo_turret_gunner7 = object_tangible_shipcontrol_shared_turret_ladder:new {
	gameObjectType = 8230,
	objectMenuComponent = "SoloTurretSeatMenuComponent",
	containerComponent = "ShipStationContainerComponent",
}

ObjectTemplates:addTemplate(object_tangible_shipcontrol_solo_turret_gunner7, "object/tangible/shipcontrol/solo_turret_gunner7.iff")
