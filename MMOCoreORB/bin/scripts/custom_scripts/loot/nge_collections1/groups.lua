-- Solo (goal 7, nge_collections1): drop groups; the rolls are added by custom_scripts/mobile/solo_extra_rolls.lua.

nge_col_gcw_imperial = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_col_imp_t1_dark_trooper", weight = 1041672},
		{itemTemplate = "nge_col_imp_t1_scout_trooper", weight = 1041666},
		{itemTemplate = "nge_col_imp_t1_shock_trooper", weight = 1041666},
		{itemTemplate = "nge_col_imp_t1_snow_trooper", weight = 1041666},
		{itemTemplate = "nge_col_imp_t1_storm_trooper", weight = 1041666},
		{itemTemplate = "nge_col_imp_t2_engineer", weight = 729166},
		{itemTemplate = "nge_col_imp_t2_marine", weight = 729166},
		{itemTemplate = "nge_col_imp_t2_officer", weight = 729166},
		{itemTemplate = "nge_col_imp_t2_pilot", weight = 729166},
		{itemTemplate = "nge_col_imp_t3_darth_maul", weight = 312500},
		{itemTemplate = "nge_col_imp_t3_darth_plagueis", weight = 312500},
		{itemTemplate = "nge_col_imp_t3_darth_sidious", weight = 312500},
		{itemTemplate = "nge_col_imp_t3_darth_tyranus", weight = 312500},
		{itemTemplate = "nge_col_imp_t3_darth_vader", weight = 312500},
		{itemTemplate = "nge_col_imp_t3_royal_guard", weight = 312500}
	}
}

addLootGroupTemplate("nge_col_gcw_imperial", nge_col_gcw_imperial)

nge_col_gcw_rebel = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_col_reb_t1_assault_trooper", weight = 1250000},
		{itemTemplate = "nge_col_reb_t1_battle_trooper", weight = 1250000},
		{itemTemplate = "nge_col_reb_t1_marine_trooper", weight = 1250000},
		{itemTemplate = "nge_col_reb_t1_pilot", weight = 1250000},
		{itemTemplate = "nge_col_reb_t2_engineer", weight = 875000},
		{itemTemplate = "nge_col_reb_t2_fleet_cmdr", weight = 875000},
		{itemTemplate = "nge_col_reb_t2_int_operative", weight = 875000},
		{itemTemplate = "nge_col_reb_t2_starfighter_cmdr", weight = 875000},
		{itemTemplate = "nge_col_reb_t3_chewbacca", weight = 375000},
		{itemTemplate = "nge_col_reb_t3_han_solo", weight = 375000},
		{itemTemplate = "nge_col_reb_t3_luke_skywalker", weight = 375000},
		{itemTemplate = "nge_col_reb_t3_princess_lea", weight = 375000}
	}
}

addLootGroupTemplate("nge_col_gcw_rebel", nge_col_gcw_rebel)

nge_col_force = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_col_broken_lightsaber_hilt_001", weight = 166706},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_002", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_003", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_004", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_005", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_006", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_007", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_008", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_009", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_010", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_011", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_012", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_013", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_014", weight = 166666},
		{itemTemplate = "nge_col_broken_lightsaber_hilt_015", weight = 166666},
		{itemTemplate = "nge_col_damind_shard_01", weight = 166666},
		{itemTemplate = "nge_col_damind_shard_02", weight = 166666},
		{itemTemplate = "nge_col_damind_shard_03", weight = 166666},
		{itemTemplate = "nge_col_damind_shard_04", weight = 166666},
		{itemTemplate = "nge_col_damind_shard_05", weight = 166666},
		{itemTemplate = "nge_col_dooku_datadisk_01", weight = 166666},
		{itemTemplate = "nge_col_dooku_datadisk_02", weight = 166666},
		{itemTemplate = "nge_col_dooku_datadisk_03", weight = 166666},
		{itemTemplate = "nge_col_dooku_datadisk_04", weight = 166666},
		{itemTemplate = "nge_col_dooku_datadisk_05", weight = 166666},
		{itemTemplate = "nge_col_eralam_shard_01", weight = 166666},
		{itemTemplate = "nge_col_eralam_shard_02", weight = 166666},
		{itemTemplate = "nge_col_eralam_shard_03", weight = 166666},
		{itemTemplate = "nge_col_eralam_shard_04", weight = 166666},
		{itemTemplate = "nge_col_eralam_shard_05", weight = 166666},
		{itemTemplate = "nge_col_jedi_holocron_01", weight = 166666},
		{itemTemplate = "nge_col_jedi_holocron_02", weight = 166666},
		{itemTemplate = "nge_col_jedi_holocron_03", weight = 166666},
		{itemTemplate = "nge_col_jedi_holocron_04", weight = 166666},
		{itemTemplate = "nge_col_jedi_holocron_05", weight = 166666},
		{itemTemplate = "nge_col_kasha_shard_01", weight = 166666},
		{itemTemplate = "nge_col_kasha_shard_02", weight = 166666},
		{itemTemplate = "nge_col_kasha_shard_03", weight = 166666},
		{itemTemplate = "nge_col_kasha_shard_04", weight = 166666},
		{itemTemplate = "nge_col_kasha_shard_05", weight = 166666},
		{itemTemplate = "nge_col_luxum_shard_01", weight = 166666},
		{itemTemplate = "nge_col_luxum_shard_02", weight = 166666},
		{itemTemplate = "nge_col_luxum_shard_03", weight = 166666},
		{itemTemplate = "nge_col_luxum_shard_04", weight = 166666},
		{itemTemplate = "nge_col_luxum_shard_05", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_01", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_02", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_03", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_04", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_05", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_06", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_07", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_08", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_09", weight = 166666},
		{itemTemplate = "nge_col_shattered_shard_unknown_10", weight = 166666},
		{itemTemplate = "nge_col_sith_holocron_01", weight = 166666},
		{itemTemplate = "nge_col_sith_holocron_02", weight = 166666},
		{itemTemplate = "nge_col_sith_holocron_03", weight = 166666},
		{itemTemplate = "nge_col_sith_holocron_04", weight = 166666},
		{itemTemplate = "nge_col_sith_holocron_05", weight = 166666}
	}
}

addLootGroupTemplate("nge_col_force", nge_col_force)

nge_col_treasure = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_col_col_treasure_hunter_antique_carbine", weight = 666676},
		{itemTemplate = "nge_col_col_treasure_hunter_antique_melee", weight = 666666},
		{itemTemplate = "nge_col_col_treasure_hunter_antique_pistol", weight = 666666},
		{itemTemplate = "nge_col_col_treasure_hunter_antique_rifle", weight = 666666},
		{itemTemplate = "nge_col_col_treasure_hunter_oval_gem", weight = 666666},
		{itemTemplate = "nge_col_col_treasure_hunter_trilliant_gem", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_dolovite_mask", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_hendanyn_mask", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_mandalore_mask", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_sith_mask", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_stone_01", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_stone_02", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_stone_03", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_stone_04", weight = 666666},
		{itemTemplate = "nge_col_treasure_hunter_stone_05", weight = 666666}
	}
}

addLootGroupTemplate("nge_col_treasure", nge_col_treasure)
