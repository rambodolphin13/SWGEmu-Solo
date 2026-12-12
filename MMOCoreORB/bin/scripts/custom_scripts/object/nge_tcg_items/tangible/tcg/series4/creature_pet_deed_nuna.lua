-- Solo (goal 7, nge_tcg_items): TCG house pet: drop it in a room and the pet comes out and wanders near it

object_tangible_tcg_series4_creature_pet_deed_nuna = object_tangible_tcg_series4_shared_creature_pet_deed_nuna:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_creature_pet_deed_nuna, "object/tangible/tcg/series4/creature_pet_deed_nuna.iff")
