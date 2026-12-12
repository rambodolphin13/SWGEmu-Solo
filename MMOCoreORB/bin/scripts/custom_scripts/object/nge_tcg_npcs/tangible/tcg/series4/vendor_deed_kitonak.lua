-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series4_vendor_deed_kitonak = object_tangible_tcg_series4_shared_vendor_deed_kitonak:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_vendor_deed_kitonak, "object/tangible/tcg/series4/vendor_deed_kitonak.iff")
