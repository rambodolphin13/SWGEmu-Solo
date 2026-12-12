-- Solo (goal 7, nge_tcg_npcs): TCG vendor NPC (the NGE model is dressed: no outfits)

object_mobile_vendor_special_vendor_tcg_series1_vendor_serving_droid_male = object_mobile_vendor_shared_special_vendor_tcg_series1_vendor_serving_droid_male:new {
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

ObjectTemplates:addTemplate(object_mobile_vendor_special_vendor_tcg_series1_vendor_serving_droid_male, "object/mobile/vendor/special_vendor_tcg_series1_vendor_serving_droid_male.iff")
