-- Solo (goal 7, nge_tcg_npcs): TCG vendor contract: use it to make a player vendor with this look

object_tangible_tcg_series3_vendor_deed_battle_droid = object_tangible_tcg_series3_shared_vendor_deed_battle_droid:new {
	objectMenuComponent = "SoloTcgContractMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series3_vendor_deed_battle_droid, "object/tangible/tcg/series3/vendor_deed_battle_droid.iff")
