-- Solo (goal 7, nge_npc_loot mod): written by DevKit/mods/nge_npc_loot/tools/loot.py from tools/plan.py.

nge_heroic_exar = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_heroic_exar_brazier", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_claw_s01", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_claw_s02", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_roots_s01", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_roots_s02", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_roots_s03", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_roots_s04", weight = 1250000},
		{itemTemplate = "nge_heroic_exar_torch", weight = 1250000}
	}
}

addLootGroupTemplate("nge_heroic_exar", nge_heroic_exar)

nge_heroic_imperial = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_heroic_destroyer_cooling_coil", weight = 1428574},
		{itemTemplate = "nge_heroic_destroyer_power_transformer", weight = 1428571},
		{itemTemplate = "nge_heroic_destroyer_reactor_console", weight = 1428571},
		{itemTemplate = "nge_heroic_destroyer_space_beacon", weight = 1428571},
		{itemTemplate = "nge_heroic_sm_generator", weight = 1428571},
		{itemTemplate = "nge_heroic_solar_panel", weight = 1428571},
		{itemTemplate = "nge_heroic_wall_lamp", weight = 1428571}
	}
}

addLootGroupTemplate("nge_heroic_imperial", nge_heroic_imperial)

nge_heroic_nightsister = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_heroic_axkva_min_claw", weight = 2000000},
		{itemTemplate = "nge_heroic_axkva_min_claw_light", weight = 2000000},
		{itemTemplate = "nge_heroic_axkva_min_crystal_s01", weight = 2000000},
		{itemTemplate = "nge_heroic_axkva_min_crystal_s02", weight = 2000000},
		{itemTemplate = "nge_heroic_axkva_min_crystal_s03", weight = 2000000}
	}
}

addLootGroupTemplate("nge_heroic_nightsister", nge_heroic_nightsister)

nge_heroic_tusken = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_heroic_tusken_meat_rack", weight = 2500000},
		{itemTemplate = "nge_heroic_tusken_shelves", weight = 2500000},
		{itemTemplate = "nge_heroic_tusken_stairs", weight = 2500000},
		{itemTemplate = "nge_heroic_tusken_vent_pillar", weight = 2500000}
	}
}

addLootGroupTemplate("nge_heroic_tusken", nge_heroic_tusken)

nge_npc_contraband = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_decryptor", weight = 434796},
		{itemTemplate = "nge_electronic_key", weight = 434782},
		{itemTemplate = "nge_id_chip", weight = 434782},
		{itemTemplate = "nge_laser_trap", weight = 434782},
		{itemTemplate = "nge_slave_collar", weight = 434782},
		{itemTemplate = "nge_spice_booster_blue", weight = 434782},
		{itemTemplate = "nge_spice_crash_n_burn", weight = 434782},
		{itemTemplate = "nge_spice_droid_lube", weight = 434782},
		{itemTemplate = "nge_spice_giggledust", weight = 434782},
		{itemTemplate = "nge_spice_grey_gabaki", weight = 434782},
		{itemTemplate = "nge_spice_gunjack", weight = 434782},
		{itemTemplate = "nge_spice_kliknik_boost", weight = 434782},
		{itemTemplate = "nge_spice_kwi_boost", weight = 434782},
		{itemTemplate = "nge_spice_muon_gold", weight = 434782},
		{itemTemplate = "nge_spice_neutron_pixey", weight = 434782},
		{itemTemplate = "nge_spice_pyrepenol", weight = 434782},
		{itemTemplate = "nge_spice_scramjet", weight = 434782},
		{itemTemplate = "nge_spice_sedative_h4b", weight = 434782},
		{itemTemplate = "nge_spice_shadowpaw", weight = 434782},
		{itemTemplate = "nge_spice_sweetblossom", weight = 434782},
		{itemTemplate = "nge_spice_thruster_head", weight = 434782},
		{itemTemplate = "nge_spice_yarrock", weight = 434782},
		{itemTemplate = "nge_stasis_field", weight = 434782}
	}
}

addLootGroupTemplate("nge_npc_contraband", nge_npc_contraband)

nge_npc_medical = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_bacta_ampules", weight = 370380},
		{itemTemplate = "nge_broad_spectrum_med_device", weight = 370370},
		{itemTemplate = "nge_chem_dispersion_device", weight = 370370},
		{itemTemplate = "nge_dermal_analyzer", weight = 370370},
		{itemTemplate = "nge_flask_sample_device", weight = 370370},
		{itemTemplate = "nge_healing_chemical", weight = 370370},
		{itemTemplate = "nge_large_dispersal_unit", weight = 370370},
		{itemTemplate = "nge_medical_console", weight = 370370},
		{itemTemplate = "nge_medical_device", weight = 370370},
		{itemTemplate = "nge_medical_enhance_device", weight = 370370},
		{itemTemplate = "nge_organichem_stores", weight = 370370},
		{itemTemplate = "nge_serum_vial", weight = 370370},
		{itemTemplate = "nge_spray_bottle", weight = 370370},
		{itemTemplate = "nge_spray_unit_small_01", weight = 370370},
		{itemTemplate = "nge_spray_unit_small_02", weight = 370370},
		{itemTemplate = "nge_spray_unit_small_03", weight = 370370},
		{itemTemplate = "nge_spray_unit_small", weight = 370370},
		{itemTemplate = "nge_stim_a", weight = 370370},
		{itemTemplate = "nge_substance_analyzer", weight = 370370},
		{itemTemplate = "nge_supplement_liquid", weight = 370370},
		{itemTemplate = "nge_supplement_solid", weight = 370370},
		{itemTemplate = "nge_supplement_solid_pills", weight = 370370},
		{itemTemplate = "nge_syringe", weight = 370370},
		{itemTemplate = "nge_bacta_tank", weight = 370370},
		{itemTemplate = "nge_medic_powder", weight = 370370},
		{itemTemplate = "nge_stim_medium", weight = 370370},
		{itemTemplate = "nge_stim_syringe", weight = 370370}
	}
}

addLootGroupTemplate("nge_npc_medical", nge_npc_medical)

nge_npc_military = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_atat_life_support", weight = 526330},
		{itemTemplate = "nge_electro_polearm", weight = 526315},
		{itemTemplate = "nge_frequency_jammer_wire", weight = 526315},
		{itemTemplate = "nge_hovercrate_transport", weight = 526315},
		{itemTemplate = "nge_hyperdrive_part", weight = 526315},
		{itemTemplate = "nge_imp_life_support_pack", weight = 526315},
		{itemTemplate = "nge_launcher_tube", weight = 526315},
		{itemTemplate = "nge_magseal_detector", weight = 526315},
		{itemTemplate = "nge_ration_kit_device", weight = 526315},
		{itemTemplate = "nge_rebreather", weight = 526315},
		{itemTemplate = "nge_rocket_ammo", weight = 526315},
		{itemTemplate = "nge_rocket", weight = 526315},
		{itemTemplate = "nge_scope_weapon", weight = 526315},
		{itemTemplate = "nge_shield_module", weight = 526315},
		{itemTemplate = "nge_survival_equipment", weight = 526315},
		{itemTemplate = "nge_disease_grenade", weight = 526315},
		{itemTemplate = "nge_frag_grenade", weight = 526315},
		{itemTemplate = "nge_poison_grenade", weight = 526315},
		{itemTemplate = "nge_sphere_grenade", weight = 526315}
	}
}

addLootGroupTemplate("nge_npc_military", nge_npc_military)

nge_npc_personal = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_artifact", weight = 200000},
		{itemTemplate = "nge_basket", weight = 200000},
		{itemTemplate = "nge_bottle_s01", weight = 200000},
		{itemTemplate = "nge_bottle_s02", weight = 200000},
		{itemTemplate = "nge_bottle_s03", weight = 200000},
		{itemTemplate = "nge_bottle_s04", weight = 200000},
		{itemTemplate = "nge_bowl", weight = 200000},
		{itemTemplate = "nge_briefcase", weight = 200000},
		{itemTemplate = "nge_bug_jar", weight = 200000},
		{itemTemplate = "nge_cage", weight = 200000},
		{itemTemplate = "nge_chance_cube_8", weight = 200000},
		{itemTemplate = "nge_cloth_box", weight = 200000},
		{itemTemplate = "nge_cloth_kit", weight = 200000},
		{itemTemplate = "nge_disguise_makeup_kit", weight = 200000},
		{itemTemplate = "nge_dye_set", weight = 200000},
		{itemTemplate = "nge_firework", weight = 200000},
		{itemTemplate = "nge_green_stone_necklace", weight = 200000},
		{itemTemplate = "nge_holocube_splinters", weight = 200000},
		{itemTemplate = "nge_jellyfish", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s02", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s03", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s04", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s06", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s07", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s08", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s09", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s10", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s11", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s12", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s13", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s14", weight = 200000},
		{itemTemplate = "nge_jewelry_ear_s15", weight = 200000},
		{itemTemplate = "nge_jewelry_setting", weight = 200000},
		{itemTemplate = "nge_ledger", weight = 200000},
		{itemTemplate = "nge_metal_ball", weight = 200000},
		{itemTemplate = "nge_metal_barrel", weight = 200000},
		{itemTemplate = "nge_metal_case", weight = 200000},
		{itemTemplate = "nge_notebook", weight = 200000},
		{itemTemplate = "nge_pearl", weight = 200000},
		{itemTemplate = "nge_place_setting", weight = 200000},
		{itemTemplate = "nge_preserved_bugs", weight = 200000},
		{itemTemplate = "nge_prop_jacket", weight = 200000},
		{itemTemplate = "nge_rock", weight = 200000},
		{itemTemplate = "nge_scroll", weight = 200000},
		{itemTemplate = "nge_shisa", weight = 200000},
		{itemTemplate = "nge_shoe_soul", weight = 200000},
		{itemTemplate = "nge_tech_food_basket", weight = 200000},
		{itemTemplate = "nge_writing_utensils", weight = 200000},
		{itemTemplate = "nge_bottle_liquid", weight = 200000},
		{itemTemplate = "nge_jedi_relic_01", weight = 200000}
	}
}

addLootGroupTemplate("nge_npc_personal", nge_npc_personal)

nge_npc_tech = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_aero_magnifier", weight = 175472},
		{itemTemplate = "nge_answering_machine", weight = 175438},
		{itemTemplate = "nge_armor_repair_device", weight = 175438},
		{itemTemplate = "nge_blue_wiring", weight = 175438},
		{itemTemplate = "nge_building_repair_device", weight = 175438},
		{itemTemplate = "nge_camera", weight = 175438},
		{itemTemplate = "nge_canister_small_device", weight = 175438},
		{itemTemplate = "nge_chassis_blueprint_device", weight = 175438},
		{itemTemplate = "nge_circuit_board", weight = 175438},
		{itemTemplate = "nge_clamp", weight = 175438},
		{itemTemplate = "nge_clipon_id_badge", weight = 175438},
		{itemTemplate = "nge_clothing_repair_device", weight = 175438},
		{itemTemplate = "nge_comlink_civilian", weight = 175438},
		{itemTemplate = "nge_copper_battery", weight = 175438},
		{itemTemplate = "nge_datadisk", weight = 175438},
		{itemTemplate = "nge_datapad_flashy", weight = 175438},
		{itemTemplate = "nge_datapad", weight = 175438},
		{itemTemplate = "nge_datapad_trakball", weight = 175438},
		{itemTemplate = "nge_deed_datapad", weight = 175438},
		{itemTemplate = "nge_disk_drive", weight = 175438},
		{itemTemplate = "nge_elect_module_complex", weight = 175438},
		{itemTemplate = "nge_elect_module_misc_01", weight = 175438},
		{itemTemplate = "nge_elect_module_simple", weight = 175438},
		{itemTemplate = "nge_elect_module_wires", weight = 175438},
		{itemTemplate = "nge_elect_power_unit", weight = 175438},
		{itemTemplate = "nge_engineer_analysis_board", weight = 175438},
		{itemTemplate = "nge_fliptop_calibrator", weight = 175438},
		{itemTemplate = "nge_furniture_repair_device", weight = 175438},
		{itemTemplate = "nge_generator_device", weight = 175438},
		{itemTemplate = "nge_generic_tool_kit", weight = 175438},
		{itemTemplate = "nge_handheld_viewscreen_1", weight = 175438},
		{itemTemplate = "nge_handheld_viewscreen_2", weight = 175438},
		{itemTemplate = "nge_impulse_detector_01", weight = 175438},
		{itemTemplate = "nge_impulse_detector_02", weight = 175438},
		{itemTemplate = "nge_installation_repair_device", weight = 175438},
		{itemTemplate = "nge_motivator_device", weight = 175438},
		{itemTemplate = "nge_power_output_analyzer", weight = 175438},
		{itemTemplate = "nge_radio", weight = 175438},
		{itemTemplate = "nge_recording_rod", weight = 175438},
		{itemTemplate = "nge_red_wiring", weight = 175438},
		{itemTemplate = "nge_rng_weapon_repair_device", weight = 175438},
		{itemTemplate = "nge_rusty_toolkit", weight = 175438},
		{itemTemplate = "nge_shield_repair_device", weight = 175438},
		{itemTemplate = "nge_small_motor", weight = 175438},
		{itemTemplate = "nge_software_module", weight = 175438},
		{itemTemplate = "nge_software_module_orange", weight = 175438},
		{itemTemplate = "nge_software_module_red", weight = 175438},
		{itemTemplate = "nge_speaker", weight = 175438},
		{itemTemplate = "nge_survey_pad_adv", weight = 175438},
		{itemTemplate = "nge_tool_bundle", weight = 175438},
		{itemTemplate = "nge_tube_paste", weight = 175438},
		{itemTemplate = "nge_tubed_device", weight = 175438},
		{itemTemplate = "nge_wiring", weight = 175438},
		{itemTemplate = "nge_worklight", weight = 175438},
		{itemTemplate = "nge_binoculars_s1", weight = 175438},
		{itemTemplate = "nge_binoculars_s2", weight = 175438},
		{itemTemplate = "nge_chassis_blueprint", weight = 175438}
	}
}

addLootGroupTemplate("nge_npc_tech", nge_npc_tech)
