-- Solo (goal 7, nge_tusken_relics): rare drops from the stock Tusken Raiders and the Tusken King.
nge_tusken_relics = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_tusken_relic_bantha_braid", weight = 909100},
		{itemTemplate = "nge_tusken_relic_bantha_tooth", weight = 909090},
		{itemTemplate = "nge_tusken_relic_bracelet", weight = 909090},
		{itemTemplate = "nge_tusken_relic_gaderffi", weight = 909090},
		{itemTemplate = "nge_tusken_relic_hubba_gourd", weight = 909090},
		{itemTemplate = "nge_tusken_relic_massif_thorn", weight = 909090},
		{itemTemplate = "nge_tusken_relic_metal", weight = 909090},
		{itemTemplate = "nge_tusken_relic_sand", weight = 909090},
		{itemTemplate = "nge_tusken_relic_spirit_mask", weight = 909090},
		{itemTemplate = "nge_tusken_relic_talisman", weight = 909090},
		{itemTemplate = "nge_tusken_relic_womp_rat_tusk", weight = 909090}
	}
}

addLootGroupTemplate("nge_tusken_relics", nge_tusken_relics)

nge_tusken_king_trophy = {
	description = "",
	minimumLevel = 0,
	maximumLevel = 0,
	lootItems = {
		{itemTemplate = "nge_tusken_king_rifle_trophy", weight = 10000000}
	}
}

addLootGroupTemplate("nge_tusken_king_trophy", nge_tusken_king_trophy)
