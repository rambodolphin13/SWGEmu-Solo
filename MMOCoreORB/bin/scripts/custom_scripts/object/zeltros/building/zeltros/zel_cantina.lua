-- Written by swg tre finish (zeltros); body from pack zeltros_server/scripts/objects/custom_content/building/zeltros/zel_cantina.lua

object_building_zeltros_zel_cantina = object_building_zeltros_shared_zel_cantina:new {
	planetMapCategory = "cantina",
	skillMods = {
		{"private_med_wound_mind", 100},
		{"private_buff_mind", 100},
		{"private_med_battle_fatigue", 5},
		{"private_safe_logout", 1}
	}
}

ObjectTemplates:addTemplate(object_building_zeltros_zel_cantina, "object/building/zeltros/zel_cantina.iff")
