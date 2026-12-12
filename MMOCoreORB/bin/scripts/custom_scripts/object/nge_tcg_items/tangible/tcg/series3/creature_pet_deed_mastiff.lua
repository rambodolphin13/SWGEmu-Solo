-- Solo (goal 7, nge_tcg_items): TCG house pet: drop it in a room and the pet comes out and wanders near it

object_tangible_tcg_series3_creature_pet_deed_mastiff = object_tangible_tcg_series3_shared_creature_pet_deed_mastiff:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series3_creature_pet_deed_mastiff, "object/tangible/tcg/series3/creature_pet_deed_mastiff.iff")
