-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series5_consumable_signal_unit = object_tangible_tcg_series5_shared_consumable_signal_unit:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series5_consumable_signal_unit, "object/tangible/tcg/series5/consumable_signal_unit.iff")
