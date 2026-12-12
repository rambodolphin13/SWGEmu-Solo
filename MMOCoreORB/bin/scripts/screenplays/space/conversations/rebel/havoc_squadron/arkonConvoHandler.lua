local SpaceHelpers = require("utils.space_helpers")
local havoc = HavocSquadronScreenplay

arkonConvoHandler = conv_handler:new {}

local briefings = {"briefing", "briefing2", "briefing3", "briefing4"}
local training = {
	{line = "starships", option = "s_2a5db9a8"},
	{line = "weapons", option = "s_77758001"},
	{line = "procedures", option = "s_6065ab8b"},
	{line = "droid", option = "s_f819adf9"},
}

local function availableSkill(pPlayer, line)
	local skill = "pilot_rebel_navy_" .. line .. "_04"
	if not CreatureObject(pPlayer):hasSkill(skill) and LuaSkillManager():fulfillsSkillPrerequisitesAndXp(pPlayer, skill) then
		return skill
	end
end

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
	if ghost == nil or ghost:getPilotTier() < 4 or not SpaceHelpers:hasCompletedPilotTier(pPlayer, "rebel_navy", 3)
		or not havoc:isAqzowFinalComplete(pPlayer) or havoc:isAqzowFinalActive(pPlayer) then
		return "not_ready"
	end
	if ghost:getFactionStanding("rebel") < 0 then return "negative_faction" end
	if havoc:hasActiveArkonQuest(pPlayer) then return "has_mission" end

	local missions = havoc:getArkonProgress(pPlayer)
	local skills = SpaceHelpers:getPilotTierSkillCount(pPlayer, "rebel_navy", 4)
	if ghost:getPilotTier() >= 5 then
		if missions < 4 or skills < 4 then return "not_ready" end
		if SpaceHelpers:hasMasterSkill(pPlayer, "rebel_navy") then return "duties" end
		return "report_burke"
	end

	-- One earned training choice per finished assignment. Already-owned boxes
	-- cannot skip story missions, even when all four were granted elsewhere.
	if skills < missions then
		for _, choice in ipairs(training) do
			if availableSkill(pPlayer, choice.line) then return "training", missions end
		end
		return "duties", missions
	end
	if missions == 4 then return "transfer", missions end
	return briefings[missions + 1], missions
end

function arkonConvoHandler:getInitialScreen(pPlayer, pNpc, pConvTemplate)
	if pPlayer == nil or pNpc == nil or pConvTemplate == nil then return nil end

	local id, completed = entryScreen(pPlayer)
	if completed and completed > 0 then
		havoc:claimArkonMission(pPlayer, completed)
		if id == "duties" then
			CreatureObject(pPlayer):sendSystemMessage("Tier 4 training requires 1,000,000 space combat XP. Fly a duty assignment or return when you have enough.")
		end
	end
	return LuaConversationTemplate(pConvTemplate):getScreen(id)
end

local function trainingMenu(pPlayer, screen)
	local clone = LuaConversationScreen(screen):cloneScreen()
	local menu = LuaConversationScreen(clone)
	for _, choice in ipairs(training) do
		if availableSkill(pPlayer, choice.line) then
			menu:addOption("@conversation/corellia_rebel_tier4:" .. choice.option, "train_" .. choice.line)
		end
	end
	menu:addOption("@conversation/corellia_rebel_tier4:s_3c546115", "later")
	return clone
end

function arkonConvoHandler:runScreenHandlers(pConvTemplate, pPlayer, pNpc, selectedOption, pConvScreen)
	if pPlayer == nil or pNpc == nil or pConvTemplate == nil or pConvScreen == nil then return nil end

	local screen = LuaConversationScreen(pConvScreen):getScreenID()
	local mission = tonumber(screen:match("^accept_quest([1-4])$"))
	local duty = tonumber(screen:match("^accept_duty([1-4])$"))
	local trainingLine = screen:match("^train_(%w+)$")
	if not mission and not duty and not trainingLine and screen ~= "training" and screen ~= "report_burke" then
		return pConvScreen
	end

	-- Revalidate the character and the current assignment on every selection,
	-- including a delayed click after accepting, training or changing faction.
	local id = entryScreen(pPlayer)
	if mission and id == briefings[mission] then
		havoc:startArkonMission(pPlayer, pNpc, mission)
	elseif duty and id == "duties" then
		havoc:startArkonDuty(pPlayer, pNpc, duty)
	elseif id == "training" then
		for _, choice in ipairs(training) do
			if choice.line == trainingLine then
				local skill = availableSkill(pPlayer, choice.line)
				if skill then
					SpaceHelpers:grantSpaceSkill(pPlayer, skill, true)
					return pConvScreen
				end
			end
		end
		return trainingMenu(pPlayer, LuaConversationTemplate(pConvTemplate):getScreen(id))
	elseif screen == "report_burke" and id == "transfer" then
		local ghost = LuaPlayerObject(CreatureObject(pPlayer):getPlayerObject())
		ghost:incrementPilotTier()
		setQuestStatus(SceneObject(pPlayer):getObjectID() .. "HavocSquadronScreenplay:reportToBurke", 1)
		SpaceHelpers:addWillhamBurkeWaypoint(pPlayer)
	else
		return LuaConversationTemplate(pConvTemplate):getScreen(id)
	end
	return pConvScreen
end
