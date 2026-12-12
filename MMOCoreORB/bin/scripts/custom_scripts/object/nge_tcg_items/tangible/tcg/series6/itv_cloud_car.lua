-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series6_itv_cloud_car = object_tangible_tcg_series6_shared_itv_cloud_car:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series6_itv_cloud_car, "object/tangible/tcg/series6/itv_cloud_car.iff")
