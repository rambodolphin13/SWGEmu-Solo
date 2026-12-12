-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series6_reuseable_buff_item_shock_collar = object_tangible_tcg_series6_shared_reuseable_buff_item_shock_collar:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
	gameObjectType = 8218,
}

ObjectTemplates:addTemplate(object_tangible_tcg_series6_reuseable_buff_item_shock_collar, "object/tangible/tcg/series6/reuseable_buff_item_shock_collar.iff")
