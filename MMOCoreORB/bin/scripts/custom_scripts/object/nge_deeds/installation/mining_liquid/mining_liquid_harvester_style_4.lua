-- Solo (goal 7, nge_deeds): elite liquid harvester, a tier above heavy (installation/mining_liquid/mining_liquid_harvester_style_3: upkeep 90/h, power 75)

object_installation_mining_liquid_mining_liquid_harvester_style_4 = object_installation_mining_liquid_shared_mining_liquid_harvester_style_4:new {
	lotSize = 1,
	baseMaintenanceRate = 120,
	-- SOLAR = 1; CHEMICAL = 2; FLORA = 3; GAS = 4; GEOTHERMAL = 5; MINERAL = 6; WATER = 7; WIND = 8; FUSION = 9;
	installationType = 2,
	basePowerRate = 100,
	width = 5,
	length = 3,
	objectMenuComponent = "InstallationObjectMenuComponent",
	constructionMarker = "object/installation/mining_ore/construction/construction_mining_ore_harvester_style_heavy.iff"
}

ObjectTemplates:addTemplate(object_installation_mining_liquid_mining_liquid_harvester_style_4, "object/installation/mining_liquid/mining_liquid_harvester_style_4.iff")
