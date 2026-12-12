-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series1_consumable_hans_hydrospanner = object_tangible_tcg_series1_shared_consumable_hans_hydrospanner:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_consumable_hans_hydrospanner, "object/tangible/tcg/series1/consumable_hans_hydrospanner.iff")
