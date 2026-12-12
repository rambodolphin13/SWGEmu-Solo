-- Solo (goal 7, nge_deeds): elite ore harvester, a tier above heavy (installation/mining_ore/mining_ore_harvester_heavy: upkeep 90/h, power 75)

object_installation_mining_ore_mining_ore_harvester_elite = object_installation_mining_ore_shared_mining_ore_harvester_elite:new {
	lotSize = 1,
	baseMaintenanceRate = 120,
	-- SOLAR = 1; CHEMICAL = 2; FLORA = 3; GAS = 4; GEOTHERMAL = 5; MINERAL = 6; WATER = 7; WIND = 8; FUSION = 9;
	installationType = 6,
	basePowerRate = 100,
	width = 5,
	length = 3,
	objectMenuComponent = "InstallationObjectMenuComponent",
	constructionMarker = "object/installation/mining_ore/construction/construction_mining_ore_harvester_style_heavy.iff"
}

ObjectTemplates:addTemplate(object_installation_mining_ore_mining_ore_harvester_elite, "object/installation/mining_ore/mining_ore_harvester_elite.iff")
