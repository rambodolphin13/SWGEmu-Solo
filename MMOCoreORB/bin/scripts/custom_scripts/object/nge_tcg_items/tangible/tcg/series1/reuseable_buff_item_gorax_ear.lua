-- Solo (goal 7, nge_tcg_items): TCG item, used through SoloTcgItemMenuComponent (C++)

object_tangible_tcg_series1_reuseable_buff_item_gorax_ear = object_tangible_tcg_series1_shared_reuseable_buff_item_gorax_ear:new {
	objectMenuComponent = "SoloTcgItemMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_reuseable_buff_item_gorax_ear, "object/tangible/tcg/series1/reuseable_buff_item_gorax_ear.iff")
