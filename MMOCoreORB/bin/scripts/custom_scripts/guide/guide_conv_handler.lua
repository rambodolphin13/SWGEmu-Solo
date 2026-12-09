-- Solo: the Galactic Guide's conversation handler (custom_scripts/guide/guide.lua).
galacticGuideConvoHandler = conv_handler:new {}

function galacticGuideConvoHandler:getInitialScreen(pPlayer, pNpc, pConvTemplate)
	local convoTemplate = LuaConversationTemplate(pConvTemplate)
	return convoTemplate:getScreen("init")
end

function galacticGuideConvoHandler:runScreenHandlers(pConvTemplate, pPlayer, pNpc, selectedOption, pConvScreen)
	local screen = LuaConversationScreen(pConvScreen)

	if (screen:getScreenID() == "topics") then
		GalacticGuide:openTopics(pPlayer, pNpc)
	end

	return pConvScreen
end
