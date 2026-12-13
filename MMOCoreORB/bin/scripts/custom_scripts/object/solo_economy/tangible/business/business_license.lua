-- Solo: Business License (GOALS.md goal 5). Used inside a building you own, it founds a business there.
-- Sold by the structure deed vendor. Logic: BusinessLicenseMenuComponent (C++).
object_tangible_business_business_license = object_tangible_business_shared_business_license:new {
	gameObjectType = 8211,
	objectMenuComponent = "BusinessLicenseMenuComponent",
}

ObjectTemplates:addTemplate(object_tangible_business_business_license, "object/tangible/business/business_license.iff")
