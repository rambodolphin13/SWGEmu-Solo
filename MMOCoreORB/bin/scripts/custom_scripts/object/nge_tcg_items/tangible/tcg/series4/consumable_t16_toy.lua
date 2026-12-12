-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series4_consumable_t16_toy = object_tangible_tcg_series4_shared_consumable_t16_toy:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_consumable_t16_toy, "object/tangible/tcg/series4/consumable_t16_toy.iff")
