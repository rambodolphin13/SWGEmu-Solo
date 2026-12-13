-- From the SWGEmu-Solo root, run lua5.3 docs/jtl/tests/squadron-master-referrals.lua.
-- Start at the last tier-four journal result. Load the actual NPCs, dialogue options,
-- handlers and both Kessel quests. Stand in for engine services and space combat.
local scripts = "MMOCoreORB/bin/scripts/"
local space = scripts .. "screenplays/space/"
package.path = scripts .. "?.lua;" .. package.path
package.loaded["utils.logger"] = {}
package.loaded["managers.object.object_manager"] = {}
package.loaded["screenplays.screenplay"] = {}
local function noop() end
local function identity(x) return x end
ScreenPlay = {new = function(self, data) return setmetatable(data, {__index = self}) end}
conv_handler, Creature = ScreenPlay, ScreenPlay
CreatureObject, SceneObject, PlayerObject, LuaPlayerObject = identity, identity, identity, identity
LuaConversationScreen, LuaConversationTemplate, LuaMissionObject = identity, identity, identity
registerScreenPlay, getHashCode, merge = noop, identity, noop
AIENABLED, JTLINTERESTING, CONVERSABLE, INVULNERABLE = 1, 2, 4, 8
FACTIONIMPERIAL, FACTIONREBEL = 1, 2
CORSEC_SQUADRON, RSF_SQUADRON, SMUGGLER_SQUADRON = 1, 2, 3
HAVOC_SQUADRON, VORTEX_SQUADRON, CRIMSON_PHOENIX_SQUADRON = 4, 5, 6
BLACK_EPSILON_SQUADRON, STORM_SQUADRON, INQUISITION_SQUADRON = 7, 8, 9
-- DirectorManager supplies these symbols. Use the names as sentinels, not numeric badge IDs.
local badges = {
    [CORSEC_SQUADRON] = "PILOT_NEUTRAL_CORELLIA", [RSF_SQUADRON] = "PILOT_NEUTRAL_NABOO",
    [SMUGGLER_SQUADRON] = "PILOT_NEUTRAL_TATOOINE", [HAVOC_SQUADRON] = "PILOT_REBEL_NAVY_CORELLIA",
    [VORTEX_SQUADRON] = "PILOT_REBEL_NAVY_NABOO", [CRIMSON_PHOENIX_SQUADRON] = "PILOT_REBEL_NAVY_TATOOINE",
    [BLACK_EPSILON_SQUADRON] = "PILOT_IMPERIAL_NAVY_CORELLIA", [STORM_SQUADRON] = "PILOT_IMPERIAL_NAVY_TATOOINE",
    [INQUISITION_SQUADRON] = "PILOT_IMPERIAL_NAVY_NABOO"
}
for _, badge in pairs(badges) do _G[badge] = badge end
function isJtlEnabled() return true end
local flags
function getQuestStatus(key) return flags[key] end
function setQuestStatus(key, value) flags[key] = tostring(value) end
function removeQuestStatus(key) flags[key] = nil end
function readData() return 0 end
function readStringVectorSharedMemory() return {} end
deleteStringVectorSharedMemory, deleteData, dropObserver = noop, noop, noop
function hasObserver() return false end
function createObserver(_, class, event, player)
    assert(event == "enteredZone")
    player.observer = class
end
function giveItem(datapad, path)
    if datapad.items then
        table.insert(datapad.items, path)
        return {getDisplayedName = function() return path end}
    end
    assert(path == "object/mission/mission_object.iff")
    return {
        setTypeCRC = noop, setMissionTitle = noop, setMissionDescription = noop, sendTo = noop,
        setQuestType = function(_, value) datapad.kind = value end,
        setQuestName = function(_, value) datapad.name = value end,
        setCreatorName = function(_, value) datapad.creator = value end
    }
end
function LuaStringIdChatParameter() return {setTO = noop, setDI = noop, _getObject = noop} end
function LuaSkillManager()
    return {
        fulfillsSkillPrerequisitesAndXp = function() return true end,
        awardSkill = function(_, pilot, name) pilot.skills[name] = true end
    }
end

local player = {sendSystemMessage = noop, playMusicMessage = noop, failQuestMission = noop}
function player:getObjectID() return 42 end
function player:getPlayerObject() return self end
function player:hasCertifiedShip() return true end
function player:getSlottedObject(slot)
    if slot == "datapad" then return self.datapad end
    if slot == "inventory" then return self.inventory end
end
function player:getSquadronType() return self.squadron end
function player:getSpecies() return 0 end
function player:getGender() return 0 end
function player:addBankCredits(amount) self.credits = self.credits + amount end
function player:awardBadge(badge) table.insert(self.badges, badge) end
function awardSkill(pilot, skill)
    assert(not pilot:hasSkill(skill))
    pilot.skills[skill] = true
end
function player:getZoneName() return self.planet end
function player:getFirstName() return "Testpilot" end
function player:getFaction() return self.faction end
function player:getPilotTier() return self.tier end
function player:incrementPilotTier() self.tier = self.tier + 1 end
function player:getExperience() return 1000000 end
function player:isSquadronType(id) return self.squadron == id end
function player:isImperialPilot() return self.faction == FACTIONIMPERIAL end
function player:isRebelPilot() return self.faction == FACTIONREBEL end
function player:isNeutralPilot() return self.faction == 0 end
function player:hasSkill(name) return self.skills[name] end
function player:isJournalQuestComplete(key) return self.quests[key] == "complete" end
function player:isJournalQuestActive(key) return self.quests[key] == "active" end
function player:clearJournalQuest(key) self.quests[key] = nil end
function player:activateJournalQuest(key)
    self.quests[key] = "active"
    self.starts = self.starts + 1
end
function player:getWaypointAt(x, y, planet)
    for _, wp in ipairs(self.waypoints) do
        if wp.x == x and wp.y == y and wp.planet == planet then return wp end
    end
end
function player:addWaypoint(planet, name, _, x, _, y)
    table.insert(self.waypoints, {planet = planet, name = name, x = x, y = y})
end
function player:removeWaypoint() end

local templates, mobiles = {}, {}
CreatureTemplates = {addCreatureTemplate = function(_, npc, name) mobiles[name] = npc end}
function Creature:getTemplateObjectPath() return self.templates[1] end
function Creature:getObjectName() return self.objectName end
ConvoTemplate, ConvoScreen = ScreenPlay:new {}, ScreenPlay:new {}
function ConvoTemplate:addScreen(screen) self.screens[screen.id] = screen end
function ConvoTemplate:getScreen(id) return assert(self.screens[id], self.luaClassHandler .. ": missing " .. id) end
function ConvoScreen:getScreenID() return self.id end
function ConvoScreen:cloneScreen()
    return self:new {options = {table.unpack(self.options or {})}}
end
function ConvoScreen:addOption(label, target) table.insert(self.options, {label, target}) end
ConvoScreen.setDialogTextTU = noop
function addConversationTemplate(name, template) templates[name] = template end

require("utils.space_helpers")
dofile(space .. "SpaceQuestLogic.lua")
dofile(space .. "SpaceDestroyScreenplay.lua")
dofile(space .. "squadrons/KesselMasterEncounterScreenplay.lua")
for name in ("Assassinate Battle Delivery DeliveryNoPickup DutyDestroy DutyEscort DutyRecovery " ..
    "DutyRescue Escort Inspect Patrol Recovery Rescue SurpriseAttack Survival"):gmatch("%w+") do
    _G["Space" .. name .. "Screenplay"] = ScreenPlay:new {resetQuest = noop}
end

local function trainer(name, path, handler)
    dofile(scripts .. "mobile/space/" .. name .. ".lua")
    dofile(scripts .. "mobile/conversations/space/" .. path .. "_convo.lua")
    local npc = assert(mobiles[name], name)
    local template = assert(templates[npc.conversationTemplate], name)
    local dir = path:match("^.*/")
    dofile(space .. "conversations/" .. dir .. (handler or template.luaClassHandler) .. ".lua")
    return {npc = npc, template = template, handler = assert(_G[template.luaClassHandler])}
end
local function initial(t)
    return t.handler:getInitialScreen(player, t.npc, t.template):getScreenID()
end

-- Some trainers require follow-up questions before the acceptance reply.
local function pathTo(template, id, target, visited)
    local screen = template:getScreen(id)
    if id == target then return {screen} end
    if visited[id] or screen.stopConversation == "true" then return end
    visited[id] = true
    for _, option in ipairs(screen.options or {}) do
        local path = pathTo(template, option[2], target, visited)
        if path then
            table.insert(path, 1, screen)
            return path
        end
    end
end
local function accept(t, from, target)
    local current = initial(t)
    assert(current == from, t.template.luaClassHandler .. ": expected " .. from .. ", got " .. current)
    local path = assert(pathTo(t.template, from, target, {}), from .. " cannot reach " .. target)
    for _, screen in ipairs(path) do
        t.handler:runScreenHandlers(t.template, player, t.npc, 0, screen)
    end
end

if ... == "fixture" then
    return player, trainer, function() flags = {} return flags end
end

local declann = trainer("nial_declann", "imperial/nial_declann")
local burke = trainer("willham_burke", "rebel/willham_burke")
dofile(space .. "conversations/imperial/storm_squadron/akalColzetConvoHandler.lua")
local routes = {
    {"Storm", STORM_SQUADRON, "kilnstrider", "imperial/storm_squadron/kilnstrider", declann, "SIDE3"},
    {"BlackEpsilon", BLACK_EPSILON_SQUADRON, "insurgent", "imperial/black_epsilon_squadron/hakassha_sireen", declann, "SIDE3"},
    {"Inquisition", INQUISITION_SQUADRON, "jace_yiaso", "imperial/inquisition_squadron/barn_sinkko", declann, "SIDE4"},
    {"CrimsonPhoenix", CRIMSON_PHOENIX_SQUADRON, "ufwol", "rebel/crimson_phoenix_squadron/da_la_socuna", burke, "SIDE1", "SIDE2"},
    {"Vortex", VORTEX_SQUADRON, "extok_evin", "rebel/vortex_squadron/v3_fx", burke, "SIDE1", "SIDE2"},
    {"Smuggler", SMUGGLER_SQUADRON, "nirame_sakute", "neutral/smuggler_squadron/dravis", burke, "SIDE2"},
    {"Rsf", RSF_SQUADRON, "diness_imler", "neutral/rsf_squadron/dinge", declann, "SIDE2A", "SIDE2B"}
}

local function checkReward(master, profession)
    player.credits, player.inventory, player.badges = 0, {items = {}}, {}
    local skill = "pilot_" .. profession .. "_master"
    local faction = master == burke and "rebel" or "empire"
    local medal = "object/tangible/wearables/necklace/necklace_ace_pilot_" .. faction .. "_m.iff"
    assert(not player:hasSkill(skill))
    accept(master, "final_report", "claim_master_rewards")
    assert(player:hasSkill(skill) and initial(master) == "completed")
    -- Replay the prior reply directly as well as reopening the conversation.
    master.handler:runScreenHandlers(master.template, player, master.npc, 0,
        master.template:getScreen("claim_master_rewards"))
    assert(player.credits == 25000)
    assert(#player.inventory.items == 1 and player.inventory.items[1] == medal)
    assert(#player.badges == 1 and player.badges[1] == badges[player.squadron])
end

local function check(route)
    local name, id, npc, path, master = table.unpack(route)
    dofile(space .. "squadrons/" .. name .. "SquadronScreenplay.lua")
    if name == "Storm" then dofile(space .. "squadrons/StormSquadronTier4Screenplay.lua") end
    if name == "BlackEpsilon" then dofile(space .. "squadrons/BlackEpsilonSquadronMissionScreenplay.lua") end
    local squad = _G[name .. "SquadronScreenplay"]
    local teacher = trainer(npc, path)
    local opposite = master == burke and declann or burke
    local side = master == burke and "rebel" or "imperial"
    local profession = path:match("^neutral/") and "neutral" or side .. "_navy"
    local mission = "master_" .. side .. "_"
    local referral = name == "Rsf" and "RsfSquadronScreenplay:reportToDeclann"
        or master == declann and "ImperialMasterPilot:DeclannHandoff" or name .. "SquadronScreenplay:reportToBurke"
    for i = 6, #route do
        local terminal = squad["TIER4_QUEST_STRING_4_" .. route[i]]
        local final = assert(_G[terminal.type .. "_" .. terminal.name], terminal.name)
        local journal = "spacequest/" .. final.questType .. "/" .. final.questName
        local reward = "42" .. squad.TIER4_QUEST_STRING_4.name .. ":reward"
        player.tier, player.squadron = 4, id
        player.faction = profession == "neutral" and 0 or master == burke and FACTIONREBEL or FACTIONIMPERIAL
        player.planet = master == burke and "corellia" or "naboo"
        player.datapad, player.skills, player.quests, flags = {}, {}, {[journal] = "complete"}, {[reward] = "1"}
        player.waypoints, player.observer, player.starts = {}, nil, 0
        for _, skill in ipairs({"starships", "procedures", "weapons"}) do
            player.skills["pilot_" .. profession .. "_" .. skill .. "_04"] = true
        end
        local training = teacher.handler:getInitialScreen(player, teacher.npc, teacher.template)
        assert(training.id == "ready_train_tier4" and player.tier == 4, training.id)
        assert(initial(master) == "not_eligible" and initial(opposite) == "not_eligible")
        local menu = teacher.handler:runScreenHandlers(teacher.template, player, teacher.npc, 0, training)
        local trained
        for index, option in ipairs(menu.options) do
            if option[2] == "tier4_train_droid" then
                trained = teacher.handler:runScreenHandlers(teacher.template, player, teacher.npc, index - 1,
                    teacher.template:getScreen(option[2]))
            end
        end
        assert(trained and trained.id == "master_mission", trained and trained.id or "missing training reply")
        assert(player.skills["pilot_" .. profession .. "_droid_04"] and player.tier == 5)
        local x, y = master == burke and 3083 or -5500, master == burke and 5203 or 4400
        if name == "Rsf" or name == "Smuggler" or name == "CrimsonPhoenix" then
            -- Closing the trainer after the last lesson must leave the early marker intact.
            assert(player:getWaypointAt(x, y, player.planet), "missing early waypoint")
        end
        accept(teacher, "master_mission", "accept_master_mission")
        assert(player.tier == 5 and player.starts == 0 and flags["42" .. referral] == "1")
        assert(#player.waypoints == 1 and player:getWaypointAt(x, y, player.planet).name == master.npc.objectName)
        player.waypoints = {} -- deleted by the pilot
        local offer = master == burke and SpaceHelpers.addWillhamBurkeWaypoint or SpaceHelpers.addImperialMasterTrainerWaypoint
        offer(SpaceHelpers, player)
        offer(SpaceHelpers, player)
        assert(#player.waypoints == 1 and player:getWaypointAt(x, y, player.planet).name == master.npc.objectName)
        assert(initial(opposite) == "not_eligible")
        for stage = 1, 2 do
            local key = mission .. stage
            local quest = _G["destroy_" .. key]
            assert(quest.questZone == "space_light1")
            local tracking = name == "Rsf" and "MASTER_QUEST_STRING" or "TIER4_QUEST_STRING_MASTER"
            local tracked = squad[tracking .. (stage == 1 and "" or "_2")]
            assert(tracked.type == "destroy" and tracked.name == key, "wrong trainer quest " .. tracked.name)
            local routesShown = 0
            local previous = player.sendSystemMessage
            function player:sendSystemMessage(message)
                if type(message) == "string" and message:find("/hyperspace kessel", 1, true) then
                    routesShown = routesShown + 1
                end
            end
            if stage == 1 then
                accept(master, "briefing", "accept_master_mission")
            else
                accept(master, "second_assignment_intro", "accept_second_master_mission")
            end
            player.sendSystemMessage = previous
            assert(routesShown == 1, "missing or repeated Kessel directions for " .. key)
            local active = "spacequest/destroy/" .. key
            assert(player.starts == stage and player:isJournalQuestActive(active))
            assert(player.datapad.kind == "destroy" and player.datapad.name == key)
            assert(player.datapad.creator == master.npc.objectName and player.observer == quest.className)
            assert(initial(master) == "on_mission" and player.tier == 5)
            player.quests[active] = "complete"
        end
        checkReward(master, profession)
        if name == "Smuggler" then
            local unrelated = "spacequest/destroy/master_imperial_1"
            player.quests[unrelated] = "complete"
            squad:resetTier4Quests(player)
            assert(not flags["42" .. referral] and player:isJournalQuestComplete(unrelated))
            for stage = 1, 2 do assert(not player.quests["spacequest/destroy/" .. mission .. stage]) end
        end
    end
end
local errors = {}
for _, route in ipairs(routes) do
    local ok, err = pcall(check, route)
    if not ok then errors[#errors + 1] = route[1] .. ": " .. err end
end
assert(#errors == 0, table.concat(errors, "\n"))
-- The dedicated Havoc and CorSec regressions cover their own tier-four handoffs.
-- Start at the final report here, including both allegiances for a CorSec pilot.
for _, route in ipairs({
    {HAVOC_SQUADRON, burke, "rebel_navy"}, {CORSEC_SQUADRON, burke, "neutral"},
    {CORSEC_SQUADRON, declann, "neutral"}
}) do
    local id, master, profession = table.unpack(route)
    player.squadron, player.tier, player.skills = id, 5, {}
    player.faction = id == HAVOC_SQUADRON and FACTIONREBEL or 0
    local side = master == burke and "rebel" or "imperial"
    flags = {}
    if id == CORSEC_SQUADRON then
        flags["42CorsecSquadronScreenplay:reportTo" .. (master == burke and "Burke" or "Declann")] = "1"
    end
    player.quests = {["spacequest/destroy/master_" .. side .. "_2"] = "complete"}
    checkReward(master, profession)
end
print("PASS seven squadron referrals, both Kessel journals, all nine master awards and replay protection")
