-- Solo (goal 7, nge_deeds): elite flora harvester, a tier above heavy (installation/mining_organic/mining_organic_flora_farm_heavy: upkeep 90/h, power 75)

object_installation_mining_organic_mining_organic_flora_farm_elite = object_installation_mining_organic_shared_mining_organic_flora_farm_elite:new {
	lotSize = 1,
	baseMaintenanceRate = 120,
	-- SOLAR = 1; CHEMICAL = 2; FLORA = 3; GAS = 4; GEOTHERMAL = 5; MINERAL = 6; WATER = 7; WIND = 8; FUSION = 9;
	installationType = 3,
	basePowerRate = 100,
	width = 5,
	length = 3,
	objectMenuComponent = "InstallationObjectMenuComponent",
	constructionMarker = "object/installation/mining_ore/construction/construction_mining_ore_harvester_style_heavy.iff"
}

ObjectTemplates:addTemplate(object_installation_mining_organic_mining_organic_flora_farm_elite, "object/installation/mining_organic/mining_organic_flora_farm_elite.iff")
