-- Run from SWGEmu-Solo with lua5.3 docs/jtl/tests/havoc-arkon.lua.
-- Use the actual conversations, tier checks, survival and battle event routing.
-- Engine objects, journal storage, timers and ship cleanup are stand-ins.
local scripts = "MMOCoreORB/bin/scripts/"
local space = scripts .. "screenplays/space/"
package.path = scripts .. "?.lua;" .. package.path
package.loaded["utils.logger"] = {}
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
ConvoScreen = ScreenPlay:new {cloneScreen = identity, setDialogTextTU = noop}
function ConvoScreen:getScreenID() return self.id end
for name in ("Assassinate Delivery DeliveryNoPickup Destroy DutyDestroy DutyEscort DutyRecovery DutyRescue " ..
	"Escort Inspect Patrol Recovery Rescue SurpriseAttack"):gmatch("%w+") do
	_G["Space" .. name .. "Screenplay"] = ScreenPlay
end
require("utils.space_helpers")
-- Exercise the actual include lists as well as the NPC's conversation flag.
local templates, mobs = {}, {}
function addConversationTemplate(name, value) templates[name] = value end
Creature, CreatureTemplates = ScreenPlay, {}
function CreatureTemplates:addCreatureTemplate(mob, name) mobs[name] = mob end
AIENABLED, CONVERSABLE, JTLINTERESTING = 1, 2, 4
function includeFile(file)
	if file == "space/warvog_arkon.lua" or file:match("havoc_squadron/a%w+_convo%.lua$") then
		dofile(scripts .. "mobile/" .. file)
	elseif file == "space/squadrons/HavocSquadronScreenplay.lua" or file:match("havoc_squadron/a%w+ConvoHandler%.lua$")
		or file == "space/SpaceQuestLogic.lua" or file == "space/SpaceSurvivalScreenplay.lua" or file == "space/SpaceBattleScreenplay.lua" then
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
function getRandomNumber() return 123 end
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
local player = {tier = 3, faction = 0, squadron = 9, rebel = true}
function getSceneObject(id) if id == 42 then return player end end
function player:getObjectID() return 42 end
function player:getPlayerObject() return self end
function player:getFirstName() return "Pilot" end
function player:getPilotTier() return self.tier end
function player:incrementPilotTier() self.tier = self.tier + 1 end
function player:isSquadronType(n) return n == self.squadron end
function player:getFactionStanding() return self.faction end
function player:isRebelPilot() return self.rebel end
function player:isImperialPilot() return false end
function player:isNeutralPilot() return false end
function player:hasSkill(name) return name ~= self.missing end
function player:getZoneName() return "lok" end
function player:getRootParent() return self.ship end
function player:sendSystemMessage(message) self.message = message end
function player:playEffect() end
function player:getSpecies() return 0 end
function player:addWaypoint(zone, _, _, x, z, y)
	assert(zone == "lok" and x == 406 and y == 5091)
	waypoints = waypoints + 1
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
function SpaceHelpers:failSpaceQuest(p, t, n) journal[path(t, n)] = nil end
function SpaceHelpers:sendQuestReward() rewards = rewards + 1 end
SpaceHelpers.clearQuestWaypoint = noop
SpaceHelpers.completeSpaceQuestTask, SpaceHelpers.activateSpaceQuestTask = noop, noop
SpaceHelpers.isSpaceQuestTaskComplete = function() return false end
SpaceSurvivalScreenplay.despawnShips, SpaceBattleScreenplay.despawnShips = noop, noop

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
	assert(rewards == 0 and not havoc:isArkonFirstComplete(player))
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
	assert(arkon() == "mission_complete" and arkon() == "mission_complete" and rewards == 1)
	havoc:resetArkonQuests(player)
	assert(arkon() == "briefing" and journal[last] == "complete")
	rewards = 0
end
print("Havoc OK: 23 side quest reset IDs, Aqzow transfer, Arkon gates, retry, timer, range checks, both battle routes and one claim per route")
