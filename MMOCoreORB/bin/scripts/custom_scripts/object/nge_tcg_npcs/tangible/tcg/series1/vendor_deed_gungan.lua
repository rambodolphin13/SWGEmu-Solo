-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series1_vendor_deed_gungan = object_tangible_tcg_series1_shared_vendor_deed_gungan:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_vendor_deed_gungan, "object/tangible/tcg/series1/vendor_deed_gungan.iff")
