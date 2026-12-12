-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series6_reuseable_buff_item_auto_feeder = object_tangible_tcg_series6_shared_reuseable_buff_item_auto_feeder:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series6_reuseable_buff_item_auto_feeder, "object/tangible/tcg/series6/reuseable_buff_item_auto_feeder.iff")
