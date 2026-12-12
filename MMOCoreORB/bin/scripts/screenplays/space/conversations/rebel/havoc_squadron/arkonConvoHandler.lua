local SpaceHelpers = require("utils.space_helpers")
local havoc = HavocSquadronScreenplay

arkonConvoHandler = conv_handler:new {}

local function entryScreen(pPlayer)
	if not isJtlEnabled() or not SpaceHelpers:isRebelPilot(pPlayer) then
		return "not_rebel"
	end
	if not SpaceHelpers:isHavocSquadron(pPlayer) then
		return "not_havoc"
	end

	local pGhost = CreatureObject(pPlayer):getPlayerObject()
	if pGhost == nil then return "not_ready" end
	local ghost = LuaPlayerObject(pGhost)
	if ghost == nil or ghost:getPilotTier() ~= 4 or not SpaceHelpers:hasCompletedPilotTier(pPlayer, "rebel_navy", 3)
		or not havoc:isAqzowFinalComplete(pPlayer) or havoc:isAqzowFinalActive(pPlayer) then
		return "not_ready"
	end
	if ghost:getFactionStanding("rebel") < 0 then return "negative_faction" end
	if havoc:isArkonFirstActive(pPlayer) then return "has_mission" end
	if havoc:isArkonFirstComplete(pPlayer) then return "mission_complete" end
	return "briefing"
end

function arkonConvoHandler:getInitialScreen(pPlayer, pNpc, pConvTemplate)
	if pPlayer == nil or pNpc == nil or pConvTemplate == nil then return nil end

	local id = entryScreen(pPlayer)
	if id == "mission_complete" then
		local key = SceneObject(pPlayer):getObjectID() .. havoc.TIER4_QUEST_STRING_1.name .. ":reward"
		if getQuestStatus(key) ~= "1" then
			setQuestStatus(key, 1)
			survival_corellia_rebel_tier4_1:rewardPlayer(pPlayer)
		end
	end
	return LuaConversationTemplate(pConvTemplate):getScreen(id)
end

function arkonConvoHandler:runScreenHandlers(pConvTemplate, pPlayer, pNpc, selectedOption, pConvScreen)
	if pPlayer == nil or pNpc == nil or pConvTemplate == nil or pConvScreen == nil then return nil end

	if LuaConversationScreen(pConvScreen):getScreenID() == "accept_quest1" then
		-- Revalidate on selection in case the pilot changed state during the briefing.
		local id = entryScreen(pPlayer)
		if id ~= "briefing" then return LuaConversationTemplate(pConvTemplate):getScreen(id) end
		havoc:startArkonFirst(pPlayer, pNpc)
	end
	return pConvScreen
end
