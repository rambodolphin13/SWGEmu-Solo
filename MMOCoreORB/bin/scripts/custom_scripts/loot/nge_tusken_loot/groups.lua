-- Solo (goal 7, nge_tusken_loot): drops from the stock Tusken Raiders.
nge_tusken_junk = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_heroic_tusken_cargo_pocket", weight = 1666670},
		{itemTemplate = "nge_heroic_tusken_disabled_beacon", weight = 1666666},
		{itemTemplate = "nge_heroic_tusken_medic_kit", weight = 1666666},
		{itemTemplate = "nge_heroic_tusken_old_capacitor", weight = 1666666},
		{itemTemplate = "nge_heroic_tusken_shredded_shoe", weight = 1666666},
		{itemTemplate = "nge_heroic_tusken_slave_collar", weight = 1666666}
	}
}

addLootGroupTemplate("nge_tusken_junk", nge_tusken_junk)
