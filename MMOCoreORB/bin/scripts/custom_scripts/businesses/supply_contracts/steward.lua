SupplyContractSteward = ScreenPlay:new { numberOfActs = 1 }
registerScreenPlay("SupplyContractSteward", true)

function SupplyContractSteward:start()
	local dest = SupplyContractTemplates.mos_eisley_cantina_maroj.destination
	if not SupplyContractsConfig.enabled or not isZoneEnabled(dest.planet) then return end
	local npc = spawnMobile(dest.planet, "supply_contract_steward", 0, 17, -0.895, 3, 180, dest.cell)
	if not npc then SupplyContracts:warn("Could not spawn the Mos Eisley kitchen steward") end
end

supplyStewardHandler = conv_handler:new {}

function supplyStewardHandler:getInitialScreen(pPlayer, pNpc, pTemplate)
	return LuaConversationTemplate(pTemplate):getScreen("board")
end

function supplyStewardHandler:runScreenHandlers(pTemplate, pPlayer, pNpc, selection, pScreen)
	SupplyContracts:openBoard(pPlayer)
	return pScreen
end
