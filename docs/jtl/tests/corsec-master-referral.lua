-- From the SWGEmu-Solo root, run lua5.3 docs/jtl/tests/corsec-master-referral.lua
-- Load the actual CorSec reset, training checks, waypoints and three conversation handlers.
-- Stand in for engine objects, quest storage and the Kessel encounter itself.
local scripts = "MMOCoreORB/bin/scripts/"
package.path = scripts .. "?.lua;" .. package.path
package.loaded["utils.logger"] = {}
package.loaded["managers.object.object_manager"] = {}
local function identity(x) return x end
local function noop() end
CreatureObject, SceneObject, PlayerObject, LuaPlayerObject = identity, identity, identity, identity
LuaConversationTemplate, LuaConversationScreen, getHashCode = identity, identity, identity
CORSEC_SQUADRON, RSF_SQUADRON, SMUGGLER_SQUADRON = 1, 2, 3
local enabled = true
function isJtlEnabled() return enabled end
local flags = {}
function getQuestStatus(key) return flags[key] end
function setQuestStatus(key, value) flags[key] = tostring(value) end
function removeQuestStatus(key) flags[key] = nil end

registerScreenPlay = noop
SpaceQuestLogic = {SIDE_QUEST_SPLIT_TYPES = {}}
ScreenPlay = {new = function(_, t) t.resetQuest = noop return t end}
for name in ("Assassinate Battle Delivery Destroy DutyDestroy DutyEscort DutyRecovery DutyRescue " ..
	"Escort Inspect Patrol Recovery SurpriseAttack Survival"):gmatch("%w+") do
	_G["Space" .. name .. "Screenplay"] = ScreenPlay
end
conv_handler = ScreenPlay
require("utils.space_helpers")
dofile(scripts .. "screenplays/space/squadrons/CorsecSquadronScreenplay.lua")
local conv = scripts .. "screenplays/space/conversations/"
dofile(conv .. "neutral/corsec_squadron/turoldineConvoHandler.lua")
dofile(conv .. "rebel/willhamBurkeConvoHandler.lua")
dofile(conv .. "imperial/nialDeclannConvoHandler.lua")

local terminal = "spacequest/assassinate/corellia_privateer_tier4_4d"
local receipt = "42corellia_privateer_tier4_4a:reward"
function assassinate_corellia_privateer_tier4_4a:rewardPlayer()
	assert(flags[receipt] == "1")
end
local player = {}
function player:getObjectID() return 42 end
function player:getPlayerObject() return self end
function player:getFirstName() return "Testpilot" end
function player:getFaction() return 0 end
function player:getPilotTier() return self.tier end
function player:setPilotTier(tier) self.tier = tier end
function player:incrementPilotTier() self.tier = self.tier + 1 end
function player:isSquadronType(squadron) return squadron == self.squadron end
function player:isNeutralPilot() return self.neutral end
function player:isImperialPilot() return false end
function player:isRebelPilot() return false end
function player:hasSkill(name) return self.skills[name] end
function player:isJournalQuestComplete(key) return self.quests[key] == "complete" end
function player:isJournalQuestActive(key) return self.quests[key] == "active" end
function player:clearJournalQuest(key) self.quests[key] = nil end
function player:getWaypointAt() return nil end
function player:addWaypoint(planet, name)
	self.waypoints[#self.waypoints + 1] = planet .. "/" .. name
end
local function graduate()
	flags, player.quests, player.waypoints = {}, {[terminal] = "complete"}, {}
	player.tier, player.squadron, player.neutral = 4, CORSEC_SQUADRON, true
	player.skills = {pilot_neutral_starships_04 = true, pilot_neutral_weapons_04 = true,
		pilot_neutral_procedures_04 = true, pilot_neutral_droid_04 = true}
end

local template = {getScreen = function(_, id) return id end}
local npc = {}
local function initial(handler) return handler:getInitialScreen(player, npc, template) end
local function respond(handler, id)
	local screen = {getScreenID = function() return id end, cloneScreen = identity, setDialogTextTU = noop}
	handler:runScreenHandlers(template, player, npc, 0, screen)
end

local routes = {
	{reply = "should_help_alliance", trainer = willhamBurkeConvoHandler,
		waypoint = "corellia/@npc_spawner_n:willham_burke", mission = "master_rebel_1"},
	{reply = "decide_assist_empire", trainer = nialDeclannConvoHandler,
		waypoint = "naboo/@npc_spawner_n:nial_declann", mission = "master_imperial_1"}
}
for i, route in ipairs(routes) do
	local other = routes[3 - i]
	graduate()
	assert(initial(turoldineConvoHandler) == "master_mission" and player.tier == 5)
	assert(initial(route.trainer) == "not_eligible")
	respond(turoldineConvoHandler, "odd_requests")
	assert(flags[receipt] == "1" and next(flags) == receipt and not next(flags, receipt))
	respond(turoldineConvoHandler, route.reply)
	respond(turoldineConvoHandler, route.reply)
	assert(initial(route.trainer) == "briefing" and initial(other.trainer) == "not_eligible")
	assert(#player.waypoints == 1 and player.waypoints[1] == route.waypoint)

	-- Change the referral and back before accepting a mission.
	respond(turoldineConvoHandler, other.reply)
	assert(initial(other.trainer) == "briefing" and initial(route.trainer) == "not_eligible")
	respond(turoldineConvoHandler, route.reply)
	local key = "spacequest/destroy/" .. route.mission
	_G["destroy_" .. route.mission] = {resetQuest = noop, startQuest = function() player.quests[key] = "active" end}
	_G["destroy_" .. route.mission:gsub("_1$", "_2")] = {resetQuest = noop}
	respond(route.trainer, "accept_master_mission")
	assert(player.quests[key] == "active")
	respond(turoldineConvoHandler, other.reply)
	assert(initial(route.trainer) == "on_mission" and initial(other.trainer) == "not_eligible")
	player.quests[key] = "complete"
	respond(turoldineConvoHandler, other.reply)
	assert(initial(route.trainer) == "second_assignment_intro" and initial(other.trainer) == "not_eligible")
	CorsecSquadronScreenplay:resetTuroldineQuests(player)
	assert(not next(flags) and player.tier == 4)
end

for _, invalidate in ipairs({
	function() enabled = false end,
	function() player.squadron = RSF_SQUADRON end,
	function() player.neutral = false end,
	function() player.tier = 4 end,
	function() player.skills.pilot_neutral_master = true end,
	function() player.skills.pilot_neutral_droid_04 = nil end,
	function() player.quests[terminal] = nil end
}) do
	graduate()
	enabled, player.tier = true, 5
	invalidate()
	for _, route in ipairs(routes) do respond(turoldineConvoHandler, route.reply) end
	assert(not next(flags) and #player.waypoints == 0)
end
print("PASS CorSec master referrals, trainer acceptance, reset and eligibility checks")
