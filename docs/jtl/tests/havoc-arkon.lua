-- Run from SWGEmu-Solo with lua5.3 docs/jtl/tests/havoc-arkon.lua.
-- Load the actual Arkon and Burke conversations, skill gates and quest classes.
-- Engine objects, journal storage, timers and ship cleanup are stand-ins.
local scripts = "MMOCoreORB/bin/scripts/"
local space = scripts .. "screenplays/space/"
package.path = scripts .. "?.lua;" .. package.path
Logger = {log = function(_, message) error(message) end}
package.loaded["utils.logger"] = Logger
package.loaded["managers.object.object_manager"] = {}
package.loaded["screenplays.screenplay"] = {}
local function identity(x) return x end
local function noop() end
CreatureObject, SceneObject, PlayerObject, LuaPlayerObject = identity, identity, identity, identity
LuaConversationTemplate, LuaConversationScreen, getHashCode = identity, identity, identity
registerScreenPlay, dropObserver, createObserver = noop, noop, noop
hasObserver = function() return false end
HAVOC_SQUADRON = 9
ScreenPlay = {new = function(self, t) return setmetatable(t, {__index = self}) end, resetQuest = noop}
conv_handler = ScreenPlay
ConvoTemplate = ScreenPlay:new {}
function ConvoTemplate:addScreen(s) self.screens[s.id] = s end
function ConvoTemplate:getScreen(id) return assert(self.screens[id], id) end
ConvoScreen = ScreenPlay:new {setDialogTextTU = noop}
function ConvoScreen:cloneScreen()
	local copy = ConvoScreen:new {id = self.id, options = {}}
	for _, option in ipairs(self.options) do table.insert(copy.options, option) end
	return copy
end
function ConvoScreen:addOption(text, destination) table.insert(self.options, {text, destination}) end
function ConvoScreen:getScreenID() return self.id end
require("utils.space_helpers")
-- Exercise the actual include lists as well as the NPC's conversation flag.
local templates, mobs = {}, {}
function addConversationTemplate(name, value) templates[name] = value end
Creature, CreatureTemplates = ScreenPlay, {}
function CreatureTemplates:addCreatureTemplate(mob, name) mobs[name] = mob end
AIENABLED, CONVERSABLE, JTLINTERESTING = 1, 2, 4
function includeFile(file)
	if file == "space/warvog_arkon.lua" or file:match("havoc_squadron/a%w+_convo%.lua$") or file:match("willham_burke_convo%.lua$") then
		dofile(scripts .. "mobile/" .. file)
	elseif file == "space/squadrons/HavocSquadronScreenplay.lua" or file:match("havoc_squadron/a%w+ConvoHandler%.lua$")
		or file == "space/squadrons/KesselMasterEncounterScreenplay.lua" or file:match("willhamBurkeConvoHandler%.lua$")
		or file == "space/SpaceQuestLogic.lua" or file:match("^space/Space%w+Screenplay%.lua$") then
		dofile(scripts .. "screenplays/" .. file)
	end
end
dofile(scripts .. "mobile/space/serverobjects.lua")
dofile(scripts .. "mobile/conversations/space/space_conversations.lua")
dofile(space .. "screenplays.lua")
local npc = assert(mobs.warvog_arkon)
assert(npc.optionsBitmask == AIENABLED + CONVERSABLE + JTLINTERESTING)
assert(templates[npc.conversationTemplate] == arkon_convo and _G[arkon_convo.luaClassHandler] == arkonConvoHandler)
for _, s in pairs(arkon_convo.screens) do
	for _, option in ipairs(s.options) do arkon_convo:getScreen(option[2]) end
end

local enabled, flags, journal, cleared, events = true, {}, {}, {}, {}
local data, delays = {}, {}
local starts, rewards, waypoints = 0, 0, 0
function isJtlEnabled() return enabled end
function getQuestStatus(k) return flags[k] end
function setQuestStatus(k, v) flags[k] = tostring(v) end
function removeQuestStatus(k) flags[k] = nil end
function readData(k) return data[k] or 0 end
function writeData(k, v) data[k] = v end
function deleteData(k) data[k] = nil end
function getRandomNumber(min) return min or 1 end
function cancelEvent(class, method) events[class .. ":" .. method] = nil end
function createEvent(ms, class, method, p, argument)
	delays[class .. ":" .. method] = ms
	events[class .. ":" .. method] = function() _G[class][method](_G[class], p, argument) end
end
local function fire(key, ms)
	assert(delays[key] == ms, key)
	local event = assert(events[key], key)
	events[key] = nil
	event()
end
local player = {tier = 3, faction = 0, squadron = 9, rebel = true, xp = 0, skills = {}}
local objects = {[42] = player}
function getSceneObject(id) return objects[id] end
function player:getObjectID() return 42 end
function player:getPlayerObject() return self end
function player:getFirstName() return "Pilot" end
function player:getWaypointAt() return nil end
function player:getPilotTier() return self.tier end
function player:incrementPilotTier() self.tier = self.tier + 1 end
function player:isSquadronType(n) return n == self.squadron end
function player:getSquadronType() return self.squadron end
function player:isPlayerCreature() return true end
function player:removeSpaceMissionObject() end
function player:getFactionStanding() return self.faction end
function player:isRebelPilot() return self.rebel end
function player:isImperialPilot() return false end
function player:isNeutralPilot() return false end
function player:hasSkill(name)
	if name:match("_04$") or name:match("_master$") then return self.skills[name] == true end
	return name ~= self.missing
end
local manager = {}
function LuaSkillManager() return manager end
function manager:fulfillsSkillPrerequisitesAndXp(p, skill) return p.xp >= 1000000 and skill ~= p.blocked end
function manager:awardSkill(p, skill)
	assert(not p:hasSkill(skill) and self:fulfillsSkillPrerequisitesAndXp(p, skill))
	p.xp, p.skills[skill] = p.xp - 1000000, true
end
function LuaStringIdChatParameter() return {setTO = noop, _getObject = noop} end
function player:playMusicMessage() end
function player:getZoneName() return self.zone or "lok" end
function player:getRootParent() return self.ship end
function player:sendSystemMessage(message) self.message = message end
function player:playEffect() end
function player:getSpecies() return 0 end
function player:addWaypoint(zone, _, _, x, z, y)
	if zone == "lok" or zone == "corellia" then
		assert((zone == "lok" and x == 406 and y == 5091) or (zone == "corellia" and x == 3083 and y == 5203))
		waypoints = waypoints + 1
	end
	return 43
end
function player:isJournalQuestActive(key) return journal[key] == "active" end
function player:isJournalQuestComplete(key) return journal[key] == "complete" end
function player:clearJournalQuest(key) journal[key], cleared[key] = nil, true end
local function path(t, n) return "spacequest/" .. t .. "/" .. n end
function SpaceHelpers:activateSpaceQuest(p, npc, t, n)
	starts = starts + 1
	journal[path(t, n)] = "active"
end
function SpaceHelpers:completeSpaceQuest(p, t, n) journal[path(t, n)] = "complete" end
local cleanupCalls, reenter = {}, false
function SpaceHelpers:failSpaceQuest(p, t, n)
	local key = path(t, n)
	journal[key] = nil
	cleanupCalls[key] = (cleanupCalls[key] or 0) + 1
	if reenter then
		-- Even an extra inactive callback during reset cannot run cleanup twice.
		reenter = false
		_G[t .. "_" .. n]:failQuest(p, "false")
	end
end
function SpaceHelpers:sendQuestReward() rewards = rewards + 1 end
SpaceHelpers.clearQuestWaypoint, SpaceHelpers.clearQuestWaypoints, SpaceHelpers.sendQuestUpdate = noop, noop, noop
SpaceHelpers.isInYacht = function() return false end
deleteStringVectorSharedMemory, deleteStringData = noop, noop
function readStringVectorSharedMemory() return {} end
SpaceHelpers.completeSpaceQuestTask, SpaceHelpers.activateSpaceQuestTask = noop, noop
SpaceHelpers.isSpaceQuestTaskComplete = function() return false end
-- These older Aqzow legs assume their escort vessel is already in the world.
escort_corellia_rebel_tier3_2_c.despawnShips = noop
escort_corellia_rebel_tier3_3_c.despawnShips = noop

-- The journal uses a bare name after the type. Check the actual reset calls too.
local havoc = HavocSquadronScreenplay
havoc:resetAqzowQuests(player)
havoc:resetArkonQuests(player)
local sides = 0
for key, q in pairs(havoc) do
	if key:match("^TIER[34]_QUEST_STRING_%d_SIDE%d$") then
		local mission = assert(_G[q.type .. "_" .. q.name], key)
		assert(q.name == mission.questName and q.type == mission.questType and cleared[path(q.type, q.name)], key)
		sides = sides + 1
	end
end
assert(sides == 23)
local head = "spacequest/assassinate/corellia_rebel_tier3_4"
local last = "spacequest/survival/corellia_rebel_tier3_4_d"
local first = "spacequest/survival/corellia_rebel_tier4_1"
local function aqzow() return aqzowConvoHandler:getInitialScreen(player, {}, aqzow_convo).id end
local function arkon() return arkonConvoHandler:getInitialScreen(player, {}, arkon_convo).id end
local function choose(id)
	return arkonConvoHandler:runScreenHandlers(arkon_convo, player, {}, 0, arkon_convo:getScreen(id)).id
end
journal[head], journal[last] = "complete", "active"
assert(aqzow() == "has_mission" and player.tier == 3)
player.tier = 4
assert(arkon() == "not_ready" and choose("accept_quest1") == "not_ready")
player.tier, journal[last] = 3, "complete"
assert(arkon() == "not_ready")
assert(aqzow() == "completed_aqzow" and aqzow() == "completed_aqzow" and player.tier == 4)
for _, id in ipairs({"tier4_report_arkon_polite", "tier4_report_arkon_snarky"}) do
	aqzowConvoHandler:runScreenHandlers(aqzow_convo, player, {}, 0, aqzow_convo:getScreen(id))
end
assert(waypoints == 2)
enabled = false
assert(arkon() == "not_rebel")
enabled, player.rebel = true, false
assert(arkon() == "not_rebel")
player.rebel, player.squadron = true, 8
assert(arkon() == "not_havoc")
player.squadron, player.missing = 9, "pilot_rebel_navy_weapons_03"
assert(arkon() == "not_ready")
player.missing, player.faction = nil, -1
assert(arkon() == "negative_faction")
player.faction = 0
assert(arkon() == "briefing" and choose("later") == "later" and starts == 0)
local survival = survival_corellia_rebel_tier4_1
assert(survival:getSurvivalLocation().x == 4297 and survival.survivalTime == 300)
assert(choose("accept_quest1") == "accept_quest1" and journal[first] == "active")
assert(arkon() == "has_mission" and choose("accept_quest1") == "has_mission" and starts == 1)
survival:failQuest(player, "true")
assert(next(events) == nil and arkon() == "briefing", "abandonment cannot start a battle")

local ship = {offset = 0}
function ship:isShipObject() return true end
function ship:getZoneName() return "space_dathomir" end
function ship:getWorldPositionX() return 4297 + self.offset end
function ship:getWorldPositionZ() return -3146 end
function ship:getWorldPositionY() return 1944 end
local prefix = survival.className .. ":"
for _, suffix in ipairs({"a", "b"}) do
	events = {}
	choose("accept_quest1")
	player.ship = ship
	survival:startSurvival(player)
	assert(delays[prefix .. "spawnAttackWave"] == 5000)
	assert(tonumber(player.message:match("([%d.]+) minutes")) == 5)
	if suffix == "a" then
		for i = 4, 1, -1 do
			fire(prefix .. "sendSurvivalUpdate", 60000)
			assert(tonumber(player.message:match("([%d.]+) minute")) == i)
		end
		fire(prefix .. "endSurvival", 300000)
		fire(prefix .. "completeQuest", 1000)
	else
		-- Returning inside the perimeter clears the first warning. Only three
		-- consecutive missed checks should trigger the freighter rescue.
		for _, offset in ipairs({1501, 1500, 1501, 1501}) do
			ship.offset = offset
			fire(prefix .. "checkSurvivalDistance", 10000)
			assert(journal[first] == "active")
		end
		fire(prefix .. "checkSurvivalDistance", 10000)
		assert(player.message:match(":outofrange_failed$") and not events[prefix .. "endSurvival"])
	end
	assert(rewards == 0 and havoc:getArkonProgress(player) == 0)
	local battle = "space_battle_corellia_rebel_tier4_1_" .. suffix
	local handoffs = 0
	for name in pairs(events) do
		if name:match(":startQuest$") then handoffs = handoffs + 1 end
	end
	assert(handoffs == 1)
	fire(battle .. ":startQuest", 2100)
	local mission = _G[battle]
	assert(mission:getBattleLocation().x == (suffix == "a" and 5904 or 2994))
	assert(#mission:getShipList(mission.enemyShips) > 0 and arkon() == "has_mission")
	mission:startBattle(player)
	assert(delays[battle .. ":spawnSupportShips"] == (suffix == "a" and 85000 or 30000))
	assert(delays[battle .. ":spawnEnemyShips"] == (suffix == "a" and 60000 or 45000))
	mission:completeQuest(player, "true")
	player.ship = nil
	assert(arkon() == "duties" and arkon() == "duties" and rewards == 1)
	havoc:resetArkonQuests(player)
	assert(arkon() == "briefing" and journal[last] == "complete")
	rewards = 0
end

local function activeQuest(quest)
	return player:isJournalQuestActive(path(quest.questType, quest.questName))
end
local function trainingMenu()
	return arkonConvoHandler:runScreenHandlers(arkon_convo, player, {}, 0, arkon_convo:getScreen("training"))
end
local function train(line, number)
	assert(arkon() == "duties" and arkon() == "duties" and rewards == number)
	assert(choose("train_" .. line) == "duties")
	player.xp = 1000000
	assert(arkon() == "training" and rewards == number)
	local menu = trainingMenu()
	assert(menu.id == "training" and #menu.options == 6 - number)
	assert(menu.options[1][2] == "train_" .. line and #arkon_convo.screens.training.options == 0)
	player.xp = 999999
	assert(choose("train_" .. line) == "duties", "selection must recheck XP")
	player.xp = 2000000
	assert(choose("train_" .. line) == "train_" .. line)
	assert(player.xp == 1000000 and player:hasSkill("pilot_rebel_navy_" .. line .. "_04"))
	choose("train_" .. line)
	choose("train_droid")
	assert(player.xp == 1000000, "one box per mission, no duplicate charge")
	player.xp = 0
end
local function nextQuest(parent, child)
	assert(not activeQuest(parent) and not activeQuest(child))
	fire(child.className .. ":startQuest", parent.sideQuestDelay * 1050)
	assert(activeQuest(child) and arkon() == "has_mission")
end
local function burke()
	return willhamBurkeConvoHandler:getInitialScreen(player, {}, willham_burke_convo).id
end
local function burkeSelect(id)
	return willhamBurkeConvoHandler:runScreenHandlers(willham_burke_convo, player, {}, 0, willham_burke_convo:getScreen(id))
end
local function assertRoute(quest)
	for i, pt in ipairs(quest.escortPoints) do
		assert(pt.escortNumber == i and pt.x and pt.z and pt.y and pt.zoneName == quest.questZone)
	end
end
for _, rescue in ipairs({rescue_corellia_rebel_tier4_2_b, rescue_corellia_rebel_tier4_4_b, rescue_duty_corellia_rebel_tier4_1}) do
	assert(rescue.rescueShip ~= "" and rescue.rescueLocation.x ~= 0 and #rescue.escortPoints > 0)
	assert(rescue.attackDelay < rescue.repairDelay and #rescue.escortAttackShips > 0)
	assertRoute(rescue)
end
assertRoute(escort_duty_corellia_rebel_tier4_1)
assert(recovery_duty_corellia_rebel_tier4_1.recoverShip == "lambdashuttle_troop_transport_ace")
local referral = "42HavocSquadronScreenplay:reportToBurke"
local master1, master2 = destroy_master_rebel_1, destroy_master_rebel_2
local second, delivery, diplomat = assassinate_corellia_rebel_tier4_2, delivery_no_pickup_corellia_rebel_tier4_2_a, rescue_corellia_rebel_tier4_2_b
local third, wing, retreat = space_battle_corellia_rebel_tier4_3, space_battle_corellia_rebel_tier4_3_a, survival_corellia_rebel_tier4_3_b
local fourth, spy, convoy, final = recovery_corellia_rebel_tier4_4, rescue_corellia_rebel_tier4_4_b, assassinate_corellia_rebel_tier4_4_a, space_battle_corellia_rebel_tier4_4_c
local duty = {escort_duty_corellia_rebel_tier4_1, rescue_duty_corellia_rebel_tier4_1, recovery_duty_corellia_rebel_tier4_1, destroy_duty_corellia_rebel_tier4_1}
assert(second.targetPatrols[1].x == 5144 and second.showTargetWaypointOnStart and convoy.showTargetWaypointOnStart)
assert(delivery:getLegLocation("delivery").x == 5242 and not delivery.hasPickupLeg)
assert(third:getBattleLocation().x == 4405 and third.protectAlliedShips)
assert(wing:getBattleLocation().x == 4023 and retreat:getSurvivalLocation().x == 3985)
assert(final:getBattleLocation().x == 318 and #convoy.targetPatrols == 6)

ShipAiAgent, ShipObject = identity, identity
local destroyed = {getMissionOwnerID = function() return 42 end, getObjectID = function() return 88 end, isShipAiAgent = function() return true end}
PILOT_REBEL_NAVY_CORELLIA = 1234
function player:awardBadge(value) self.badge = value end
function awardSkill(p, skill) p.skills[skill] = true end
function SpaceHelpers:spaceCreditReward(p, amount) p.credits = p.credits + amount end
function master2:grantAcePilotReward(p) p.aceRewards = p.aceRewards + 1 end

-- Stage the assigned target and let the real destruction observer queue the
-- handoff. A completion callback by itself must not advance Burke's dialogue.
local function defeatCorvette()
	local target = {
		getObjectID = function() return 89 end,
		isShipAiAgent = function() return true end,
		getShipAgentTemplateName = function() return master2.corvetteAgent end,
	}
	player.zone = master2.questZone
	writeData("42:" .. master2.className .. ":corvetteID", target:getObjectID())
	writeData("89:QuestOwner", player:getObjectID())
	writeData("89:kesselMasterCorvette", 1)
	assert(master2:notifyDestroyedShip(player, target) == 1)
	fire(master2.className .. ":completeQuest", 200)
	player.zone = nil
end

-- Run both success and fallback routes through the actual stage callbacks.
for _, fallback in ipairs({false, true}) do
	player.skills, player.tier, player.xp, player.badge, player.credits, player.aceRewards = {}, 4, 0, nil, 0, 0
	rewards, waypoints, events = 0, 0, {}
	assert(burke() == "not_eligible")
	assert(choose("report_burke") == "briefing" and flags[referral] == nil)
	journal[first], journal[path("space_battle", "corellia_rebel_tier4_4_c")] = "complete", "complete"
	assert(arkon() == "briefing" and rewards == 0, "heads and out-of-order journals cannot promote")
	journal[path("space_battle", "corellia_rebel_tier4_4_c")] = nil
	journal[path("space_battle", "corellia_rebel_tier4_1_a")] = "complete"
	assert(arkon() == "duties")
	if not fallback then
		for i, mission in ipairs(duty) do
			assert(choose("accept_duty" .. i) == "accept_duty" .. i)
			assert(activeQuest(mission) and arkon() == "has_mission")
			assert(choose("accept_duty" .. i) == "has_mission")
			mission:failQuest(player, "true")
			assert(not activeQuest(mission) and arkon() == "duties" and rewards == 1)
		end
	end
	train("starships", 1)
	assert(arkon() == "briefing2" and choose("accept_quest3") == "briefing2")
	choose("accept_quest2")
	assert(activeQuest(second) and choose("accept_quest2") == "has_mission")
	second:failQuest(player, "true")
	assert(not events[diplomat.className .. ":startQuest"] and arkon() == "briefing2")
	choose("accept_quest2")
	second:completeQuest(player, "true")
	assert(arkon() == "briefing2" and rewards == 1)
	choose("accept_quest2")
	assert(activeQuest(second) and not events[delivery.className .. ":startQuest"], "retry cancels pending handoff")
	if fallback then
		second:failAssassination(player)
		fire(second.className .. ":failQuest", 1000)
		nextQuest(second, diplomat)
		diplomat:completeQuest(player, "true")
	else
		second:completeQuest(player, "true")
		nextQuest(second, delivery)
		delivery:completeQuest(player, "true")
	end
	train("weapons", 2)
	assert(arkon() == "briefing3")
	choose("accept_quest3")
	third:failQuest(player, "true")
	assert(not events[retreat.className .. ":startQuest"] and arkon() == "briefing3")
	choose("accept_quest3")
	if fallback then
		third:notifySupportShipDestroyed(destroyed, nil)
		nextQuest(third, retreat)
		retreat:completeQuest(player, "true")
	else
		third:completeQuest(player, "true")
		nextQuest(third, wing)
		wing:completeQuest(player, "true")
	end
	train("procedures", 3)
	assert(arkon() == "briefing4" and choose("report_burke") == "briefing4")
	choose("accept_quest4")
	fourth:failQuest(player, "true")
	fourth:completeQuest(player, "true")
	assert(not events[spy.className .. ":startQuest"] and not events[convoy.className .. ":startQuest"])
	assert(arkon() == "briefing4")
	choose("accept_quest4")
	if fallback then
		writeData("42" .. fourth.className .. ":recoveryShip:", destroyed:getObjectID())
		fourth:notifyRecoveryShipDestroyed(destroyed, nil)
		fourth:continueRecovery(destroyed)
		fourth:assignRecoveryPoints(destroyed)
		fire(fourth.className .. ":finishRecovery", 2000)
		nextQuest(fourth, spy)
		spy:completeQuest(player, "true")
		nextQuest(spy, convoy)
	else
		fourth:completeQuest(player, "true")
		nextQuest(fourth, convoy)
	end
	convoy:completeQuest(player, "true")
	assert(havoc:getArkonProgress(player) == 3 and rewards == 3)
	nextQuest(convoy, final)
	final:completeQuest(player, "true")
	assert(choose("report_burke") == "duties" and flags[referral] == nil)
	train("droid", 4)
	assert(arkon() == "transfer" and burke() == "not_eligible")
	assert(choose("report_burke") == "report_burke" and flags[referral] == "1" and player.tier == 5)
	choose("report_burke")
	assert(player.tier == 5 and waypoints == 1 and arkon() == "report_burke" and rewards == 4)
	assert(burke() == "briefing")
	burkeSelect("accept_master_mission")
	assert(activeQuest(master1) and burke() == "on_mission")
	master1:completeQuest(player, "true")
	assert(player.credits == 10000)
	assert(burke() == "second_assignment_intro")
	burkeSelect("accept_second_master_mission")
	assert(activeQuest(master2) and burke() == "on_mission")
	master2:completeQuest(player, "true")
	assert(activeQuest(master2) and burke() == "on_mission")
	defeatCorvette()
	assert(burke() == "final_report")
	local beforeClaim = player.credits
	assert(beforeClaim == 10000)
	burkeSelect("claim_master_rewards")
	burkeSelect("claim_master_rewards")
	assert(player.credits - beforeClaim == 25000 and player.aceRewards == 1 and player.badge == PILOT_REBEL_NAVY_CORELLIA)
	assert(player:hasSkill("pilot_rebel_navy_master") and burke() == "completed" and arkon() == "duties")
	havoc:resetArkonQuests(player)
	assert(not flags[referral] and not journal["spacequest/destroy/master_rebel_2"] and journal[last] == "complete")
	assert(havoc:getArkonProgress(player) == 0)
end

-- MissionManager::handleMissionAbort clears the journal before calling
-- failQuest("false"). This is different from an objective loss or zone exit.
local function manualAbort(quest)
	local key = path(quest.questType, quest.questName)
	assert(journal[key] == "active", key)
	journal[key] = nil
	local previous = cleanupCalls[key] or 0
	reenter = true
	quest:failQuest(player, "false")
	assert(not reenter and cleanupCalls[key] == previous + 1, key)
	quest:failQuest(player, "false")
	quest:completeQuest(player, "true")
	assert(cleanupCalls[key] == previous + 1 and not journal[key], key)
	for name in pairs(events) do
		assert(not name:match(":startQuest$"), "abandonment must not award a follow-up")
	end
end
local stages = {survival, space_battle_corellia_rebel_tier4_1_a, space_battle_corellia_rebel_tier4_1_b,
	second, delivery, diplomat, third, wing, retreat, fourth, convoy, spy, final, table.unpack(duty)}
assert(#stages == 17)
player.tier, player.credits, player.xp = 4, 0, 0
events, rewards = {}, 0
for _, quest in ipairs(stages) do
	events = {}
	quest:startQuest(player, {})
	createEvent(1000, quest.className, "completeQuest", player, "true")
	manualAbort(quest)
	assert(not events[quest.className .. ":completeQuest"], quest.className)
end
assert(rewards == 0 and player.credits == 0)
for _, recovery in ipairs({fourth, duty[3]}) do
	events = {}
	recovery:startQuest(player, {})
	recovery:setupRecover(player)
	local spawn = recovery.className .. ":spawnRecoveryShip"
	assert(events[spawn] and delays[spawn] == 10000)
	manualAbort(recovery)
	assert(not events[spawn])
	player.message = nil
	recovery:setupRecover(player)
	recovery:spawnRecoveryShip(player)
	assert(not events[spawn] and not player.message)
end
duty[1]:setupEscort(player)
duty[1]:spawnEscortShip(player)
duty[1]:resetDutyMission(player)
assert(not player.message)

-- The transport itself also owns pending recovery and escort callbacks.
local transport = {isShipAiAgent = function() return true end, getMissionOwnerID = function() return 42 end,
	getSpawnPointInFrontOfShip = function() return {0, 0, 0} end, setPosition = noop}
function transport:setHyperspacing(value) self.departed = value end
objects[123] = transport
fourth:startQuest(player, {})
local shipKey = "42" .. fourth.className .. ":recoveryShip:"
writeData(shipKey, 123)
local callbacks = {"startRecovery", "continueRecovery", "assignRecoveryPoints", "spawnAttackWave"}
for _, callback in ipairs(callbacks) do createEvent(1000, fourth.className, callback, transport, "") end
manualAbort(fourth)
for _, callback in ipairs(callbacks) do assert(not events[fourth.className .. ":" .. callback], callback) end
assert(transport.departed and events["SpaceHelpers:delayedDestroyShipAgent"] and readData(shipKey) == 0)
objects[123] = nil

-- A child abort must still propagate to its completed parent without
-- touching any of the following assignments or enabling a fallback.
events = {}
second:startQuest(player, {})
second:completeQuest(player, "true")
fire(delivery.className .. ":startQuest", 2100)
manualAbort(delivery)
fire(second.className .. ":failQuest", 200)
assert(not journal[path(second.questType, second.questName)] and not events[diplomat.className .. ":startQuest"])
assert(rewards == 0)

-- Pilots who already have every box still have to earn each mission and
-- receive each debrief exactly once, with no additional training charge.
player.skills.pilot_rebel_navy_master = nil
assert(arkon() == "briefing")
local nextScreens = {"briefing2", "briefing3", "briefing4", "transfer"}
for i, terminal in ipairs({space_battle_corellia_rebel_tier4_1_b, delivery, retreat, final}) do
	journal[path(terminal.questType, terminal.questName)] = "complete"
	assert(arkon() == nextScreens[i] and arkon() == nextScreens[i] and rewards == i)
end
assert(player.xp == 0 and player.tier == 4)
print("Havoc OK: 23 reset IDs, both routes x4, 17 manual aborts, retries, XP and pre-trained gates, Burke Kessel 1 and 2, one mastery payout")
