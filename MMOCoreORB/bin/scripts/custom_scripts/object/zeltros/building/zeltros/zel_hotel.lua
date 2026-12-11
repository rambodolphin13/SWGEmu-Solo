-- Written by swg tre finish (zeltros); body from pack zeltros_server/scripts/objects/custom_content/building/zeltros/zel_hotel.lua

object_building_zeltros_zel_hotel = object_building_zeltros_shared_zel_hotel:new {
	planetMapCategory = "hotel",
	skillMods = {
		{"private_buff_mind", 100},
		{"private_med_battle_fatigue", 5},
		{"private_safe_logout", 1}
	}
}

ObjectTemplates:addTemplate(object_building_zeltros_zel_hotel, "object/building/zeltros/zel_hotel.iff")
