-- Solo (goal 7, nge_tcg_items): TCG house pet: drop it in a room and the pet comes out and wanders near it

object_tangible_tcg_series5_creature_pet_deed_scurrier = object_tangible_tcg_series5_shared_creature_pet_deed_scurrier:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series5_creature_pet_deed_scurrier, "object/tangible/tcg/series5/creature_pet_deed_scurrier.iff")
