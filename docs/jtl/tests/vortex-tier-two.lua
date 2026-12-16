-- Run from SWGEmu-Solo with Lua 5.3. Stage the Tier 1 referral, XP and flight outcomes.
local pilot, trainer, reset = assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
dofile("MMOCoreORB/bin/scripts/screenplays/space/squadrons/VortexSquadronScreenplay.lua")
local t = trainer("vrovel", "rebel/vortex_squadron/v3_fx")
t.npc.doAnimation = pilot.doAnimation
local flags = reset()
flags["42VortexSquadronScreenplay:v3fx_finished"] = "1"
pilot.faction, pilot.squadron, pilot.tier, pilot.planet = FACTIONREBEL, VORTEX_SQUADRON, 2, "dantooine"
pilot.starts, pilot.credits, pilot.xp = 0, 0, 0
pilot.quests, pilot.waypoints, pilot.inventory, pilot.datapad = {}, {}, {items={}}, {}
pilot.skills = {pilot_rebel_navy_novice=true}
local branches = {"starships", "weapons", "procedures", "droid"}
for _, branch in ipairs(branches) do
    pilot.skills["pilot_rebel_navy_" .. branch .. "_01"] = true
end
function pilot:getExperience(kind)
    assert(kind == "space_combat_general", kind)
    return self.xp
end
function pilot:completeJournalQuest(key)
    assert(self:isJournalQuestActive(key), key)
    self.quests[key] = "complete"
end

-- Dispatch chain callbacks immediately. This test checks the journal state
-- handed to Vrovel and leaves flight timers and ship spawns to the sandbox.
function createEvent(_, class, method, player, arg)
    if method == "startQuest" or method == "failQuest" then
        local quest = assert(_G[class], class)
        quest[method](quest, player, arg)
    end
end
function destroy_surpriseattack_vortex_mission_1:spawnSurpriseAttack() end

-- Count reward messages as well as bank credits. Mission 4 has no cash prize.
local receipts, sendReward = {}, SpaceHelpers.sendQuestReward
function SpaceHelpers:sendQuestReward(player, title)
    receipts[#receipts + 1] = title
    sendReward(self, player, title)
end

local function run(screen)
    return t.handler:runScreenHandlers(t.template, pilot, t.npc, 0, screen)
end
local function open(expected)
    local result = run(t.handler:getInitialScreen(pilot, t.npc, t.template))
    assert(result.id == expected, "expected " .. expected .. ", got " .. result.id)
    return result
end
local function choose(screen, target)
    for _, option in ipairs(screen.options) do
        if option[2] == target then return run(t.template:getScreen(target)) end
    end
    error(screen.id .. " missing " .. target)
end

local escort = "spacequest/escort/vortex_mission_1"
local inspect = "spacequest/inspect/vortex_mission_1"
local ambush = "spacequest/destroy_surpriseattack/vortex_mission_1"
local function checkLokChain()
    -- Failure at any stage should retry the original escort exactly once.
    local chain = {escort_vortex_mission_1, inspect_vortex_mission_1, destroy_surpriseattack_vortex_mission_1}
    for i, stage in ipairs({escort, inspect, ambush}) do
        for j = 1, i - 1 do
            chain[j]:completeQuest(pilot, "true")
        end
        assert(pilot:isJournalQuestActive(stage), stage)
        local before = pilot.starts
        open("tier2_has_mission")
        assert(pilot.starts == before and #receipts == 0, stage)
        chain[i]:failQuest(pilot, "true")
        assert(not pilot.quests[escort] and not pilot.quests[inspect] and not pilot.quests[ambush], stage)
        open("tier2_failed_mission1")
        assert(pilot.starts == before + 1 and pilot.quests[escort] == "active", stage)
        assert(not pilot.quests[inspect] and not pilot.quests[ambush], stage)
        open("tier2_has_mission")
        assert(pilot.starts == before + 1 and #receipts == 0 and pilot.credits == 0, stage)
        assert(not flags["42vortex_mission_1:reward"])
    end
    for _, leg in ipairs(chain) do leg:completeQuest(pilot, "true") end
    assert(pilot:isJournalQuestComplete(ambush))
end

local kinds = {"escort", "escort", "recovery", "inspect"}
local lessons = {"fighters", "component", "basics", "droid"}
for i, kind in ipairs(kinds) do
    local name = "vortex_mission_" .. i
    local key = "spacequest/" .. kind .. "/" .. name
    local flag = "42" .. name .. ":reward"
    local before = pilot.starts
    local brief = open("tier2_mission" .. i .. "_brief")
    choose(brief, "tier2_accept_mission" .. i)
    assert(pilot.datapad.kind == kind and pilot.datapad.name == name, key)
    assert(pilot.quests[key] == "active" and flags["42" .. name .. ":attempted"] == "1", key)
    open("tier2_has_mission")
    assert(pilot.starts == before + 1 and not flags[flag] and #receipts == i - 1, key)
    if i == 1 then
        checkLokChain()
    else
        _G[kind .. "_" .. name]:completeQuest(pilot, "true")
    end

    local claim = open("tier2_mission" .. i .. "_rewarded")
    assert(flags[flag] == "1" and receipts[i] == "@" .. key .. ":title", key)
    local paid = math.min(3, i) * 5000
    assert(#receipts == i and pilot.credits == paid and pilot.tier == 2, key)
    run(claim)
    pilot.xp = 59999
    local duty = open("tier2_duty_missions")
    for index, dutyType in ipairs({"destroy", "recovery", "escort"}) do
        assert(duty.options[index][2] == "tier2_" .. dutyType .. "_duty", key)
    end
    pilot.xp = 60000
    local menu = open("tier2_training_menu")
    assert(#menu.options == 5 - i, key)
    assert(#receipts == i and pilot.credits == paid, key)
    choose(menu, "tier2_train_" .. lessons[i])
    assert(pilot.skills["pilot_rebel_navy_" .. branches[i] .. "_02"], key)
    assert(pilot.tier == (i == 4 and 3 or 2), key)
    pilot.xp = 0
end
open("tier2_completed")
assert(#receipts == 4 and pilot.credits == 15000)
print("PASS Vrovel: three Lok retries, four assignments, four receipts, training gates and Tier 3 referral")
