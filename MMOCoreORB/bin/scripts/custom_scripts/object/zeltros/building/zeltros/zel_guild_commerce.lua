-- Written by swg tre finish (zeltros); body from pack zeltros_server/scripts/objects/custom_content/building/zeltros/zel_guild_commerce.lua

object_building_zeltros_zel_guild_commerce = object_building_zeltros_shared_zel_guild_commerce:new {
	planetMapCategory = "guild",
	planetMapSubCategory = "guild_commerce"
}

ObjectTemplates:addTemplate(object_building_zeltros_zel_guild_commerce, "object/building/zeltros/zel_guild_commerce.iff")
