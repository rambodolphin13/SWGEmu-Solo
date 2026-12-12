-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series1_vendor_deed_bomarr_monk = object_tangible_tcg_series1_shared_vendor_deed_bomarr_monk:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_vendor_deed_bomarr_monk, "object/tangible/tcg/series1/vendor_deed_bomarr_monk.iff")
