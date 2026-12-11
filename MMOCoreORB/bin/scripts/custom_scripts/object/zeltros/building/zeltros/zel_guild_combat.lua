-- Written by swg tre finish (zeltros); body from pack zeltros_server/scripts/objects/custom_content/building/zeltros/zel_guild_combat.lua

object_building_zeltros_zel_guild_combat = object_building_zeltros_shared_zel_guild_combat:new {
	planetMapCategory = "guild",
	planetMapSubCategory = "guild_combat"
}

ObjectTemplates:addTemplate(object_building_zeltros_zel_guild_combat, "object/building/zeltros/zel_guild_combat.iff")
