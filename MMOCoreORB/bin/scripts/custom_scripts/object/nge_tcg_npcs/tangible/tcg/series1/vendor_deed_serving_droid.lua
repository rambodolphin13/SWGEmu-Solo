-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series1_vendor_deed_serving_droid = object_tangible_tcg_series1_shared_vendor_deed_serving_droid:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_vendor_deed_serving_droid, "object/tangible/tcg/series1/vendor_deed_serving_droid.iff")
