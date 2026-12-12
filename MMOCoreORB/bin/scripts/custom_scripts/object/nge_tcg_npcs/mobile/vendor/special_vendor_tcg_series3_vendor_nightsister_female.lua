-- Solo (goal 7, nge_tcg_npcs): TCG vendor NPC (the NGE model is dressed: no outfits)

object_mobile_vendor_special_vendor_tcg_series3_vendor_nightsister_female = object_mobile_vendor_shared_special_vendor_tcg_series3_vendor_nightsister_female:new {
	templateType = VENDORCREATURE,
	optionsBitmask = 258,
	pvpStatusBitmask = 0,
	objectMenuComponent = "VendorMenuComponent",
	dataObjectComponent = "VendorDataComponent",
	containerComponent = "VendorContainerComponent",
	groundZoneComponent = "VendorZoneComponent",
	noTrade = 1,
	hair = {},
	clothing = {},
	customizationStringNames = {},
	customizationValues = {},
}

ObjectTemplates:addTemplate(object_mobile_vendor_special_vendor_tcg_series3_vendor_nightsister_female, "object/mobile/vendor/special_vendor_tcg_series3_vendor_nightsister_female.iff")
