-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series1_consumable_mandalorian_strongbox = object_tangible_tcg_series1_shared_consumable_mandalorian_strongbox:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_consumable_mandalorian_strongbox, "object/tangible/tcg/series1/consumable_mandalorian_strongbox.iff")
