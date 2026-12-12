-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series7_consumable_rocket_launcher = object_tangible_tcg_series7_shared_consumable_rocket_launcher:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series7_consumable_rocket_launcher, "object/tangible/tcg/series7/consumable_rocket_launcher.iff")
