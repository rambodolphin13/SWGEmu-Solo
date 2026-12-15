-- Solo (goal 7, nge_gifts_fish): collection fish groups, rolled by the fishing manager (managers/fishing_manager.lua).

nge_fish_naboo = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_fish_naboo_fatfish", weight = 2000000},
		{itemTemplate = "nge_fish_naboo_gooberfish", weight = 2000000},
		{itemTemplate = "nge_fish_naboo_gumfish", weight = 2000000},
		{itemTemplate = "nge_fish_naboo_mee", weight = 2000000},
		{itemTemplate = "nge_fish_naboo_see", weight = 2000000}
	}
}

addLootGroupTemplate("nge_fish_naboo", nge_fish_naboo)

nge_fish_endor = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_fish_endor_buzzfish", weight = 5000000},
		{itemTemplate = "nge_fish_endor_trout", weight = 5000000}
	}
}

addLootGroupTemplate("nge_fish_endor", nge_fish_endor)

nge_fish_dathomir = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_fish_dathomir_burra", weight = 10000000}
	}
}

addLootGroupTemplate("nge_fish_dathomir", nge_fish_dathomir)

nge_fish_yavin4 = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_fish_yavin_crawlfish", weight = 10000000}
	}
}

addLootGroupTemplate("nge_fish_yavin4", nge_fish_yavin4)

nge_fish_rare = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_fish_rare_blackfish", weight = 1428574},
		{itemTemplate = "nge_fish_rare_blowfish", weight = 1428571},
		{itemTemplate = "nge_fish_rare_bluefish", weight = 1428571},
		{itemTemplate = "nge_fish_rare_faa", weight = 1428571},
		{itemTemplate = "nge_fish_rare_laa", weight = 1428571},
		{itemTemplate = "nge_fish_rare_ray", weight = 1428571},
		{itemTemplate = "nge_fish_rare_striped", weight = 1428571}
	}
}

addLootGroupTemplate("nge_fish_rare", nge_fish_rare)
