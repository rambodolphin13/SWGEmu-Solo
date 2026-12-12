-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series4_vendor_deed_toydarian = object_tangible_tcg_series4_shared_vendor_deed_toydarian:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_vendor_deed_toydarian, "object/tangible/tcg/series4/vendor_deed_toydarian.iff")
