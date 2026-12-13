-- Run from the SWGEmu-Solo root with Lua 5.3. Load the configuration tables,
-- the Black Epsilon override in server order, and the real kill observer.
-- Set JTL_EXPORT_ROUTES=1 to emit tab-separated rows for the DevKit survey.
local export = os.getenv("JTL_EXPORT_ROUTES") == "1"
local base = "MMOCoreORB/bin/scripts/screenplays/space/"
local schema = {new = function(_, data) return data end}
local env = {
    require = function(name)
        assert(name == "utils.logger" or name == "utils.space_helpers", name)
        return {}
    end,
    ipairs = ipairs, pairs = pairs, string = string, table = table, tostring = tostring,
    registerScreenPlay = function() end,
    SpaceQuestLogic = {SIDE_QUEST_SPLIT_TYPES = {}},
    SHIP_SPAWN_SINGLE = 1,
    SHIP_SPAWN_SQUADRON = 2,
}
env._G = env
setmetatable(env, {__index = function(_, key)
    if key:match("Screen[Pp]lay$") then return schema end
end})
local function loadData(path)
    assert(loadfile(base .. path .. ".lua", "t", env))()
end
for _, name in ipairs({"Corsec", "Storm", "BlackEpsilon", "BlackEpsilonSquadronMission",
                       "Inquisition", "Vortex", "Smuggler", "CrimsonPhoenix"}) do
    local file = name:match("Mission$") and name or name .. "Squadron"
    loadData("squadrons/" .. file .. "Screenplay")
end
local zones = {}
for _, zone in ipairs({"Corellia", "Naboo", "Tatooine", "Lok"}) do
    loadData("spawning/space_" .. zone:lower() .. "_spawner")
    local spawner = assert(env["Space" .. zone .. "Spawner"])
    zones[spawner.spaceZone] = spawner.shipSpawns
end
local checked, failures = 0, 0
-- The journal names the objective independently of the spawner. Matching the
-- two Lua tables to each other alone missed a quest that pointed at droids.
local journalTargets = {
    corellia_imperial_2 = {"reb_xwing_cadet_tier1"},
    naboo_imperial_2 = {"reb_xwing_cadet_tier1"},
    naboo_rebel_2 = {"imp_tie_fighter_tier1", "imp_tie_fighter_tier1_naboo"},
    tatooine_rebel_3 = {"imp_tie_fighter_tier1", "imp_tie_fighter_tier1_tatooine"},
}
for _, name in ipairs({"corellia_privateer_2", "tatooine_imperial_2", "corellia_imperial_2",
                       "naboo_imperial_2", "naboo_rebel_2", "tatooine_privateer_2", "tatooine_rebel_3",
                       "corellia_privateer_13a"}) do
    -- DevKit consumes only Tier 1 routes in this export.
    local emit = export and name ~= "corellia_privateer_13a"
    local quest = assert(env["destroy_" .. name])
    local targets, seen = {}, {}
    for _, agent in ipairs(quest.shipTypes) do targets[agent] = true end
    for _, agent in ipairs(journalTargets[name] or {}) do
        assert(targets[agent], name .. " does not credit " .. agent)
    end
    if name == "naboo_imperial_2" then
        assert(not targets.rogue_droid_fighter_tier1_naboo, "patrol droids do not count as X-wing cadets")
    end
    assert(#quest.shipLocations > 0, name)
    if emit then
        local list = {}
        for agent in pairs(targets) do list[#list+1] = agent end
        table.sort(list)
        print("QUEST", quest.questZone, name, table.concat(list, ","))
    end
    for i, point in ipairs(quest.shipLocations) do
        local found = false
        for _, spawn in ipairs(assert(zones[quest.questZone])) do
            if spawn.x == point.x and spawn.z == point.z and spawn.y == point.y
                and spawn.spawnType == env.SHIP_SPAWN_SINGLE and spawn.totalSpawns > 0 then
                assert(spawn.minRespawn >= 0 and spawn.maxRespawn >= spawn.minRespawn,
                       "invalid respawn delay at " .. spawn.spawnName)
                if name == "corellia_privateer_13a" then
                    for _, agent in ipairs(spawn.shipSpawns) do
                        assert(targets[agent], "ineligible Lok target " .. agent .. " at " .. spawn.spawnName)
                    end
                end
                if name == "tatooine_privateer_2" or name == "corellia_privateer_2" then
                    for _, agent in ipairs(spawn.shipSpawns) do
                        if agent:match("^blacksun_") then
                            assert(targets[agent], name .. " ignores " .. agent .. " at " .. spawn.spawnName)
                        end
                    end
                end
                if name == "naboo_imperial_2" or name == "corellia_imperial_2" then
                    local cadet = false
                    for _, agent in ipairs(spawn.shipSpawns) do
                        if agent == "reb_xwing_cadet_tier1" then cadet = true end
                    end
                    assert(cadet, spawn.spawnName .. " has no X-wing cadets")
                end
                for _, agent in ipairs(spawn.shipSpawns) do
                    if targets[agent] then
                        assert(not seen[spawn.spawnName], "duplicate location in " .. name)
                        seen[spawn.spawnName] = true
                        if emit then
                            local eligible = 0
                            for _, candidate in ipairs(spawn.shipSpawns) do
                                if targets[candidate] then eligible = eligible + 1 end
                            end
                            print("POINT", name, i, point.x, point.z, point.y, spawn.spawnName,
                                  eligible, #spawn.shipSpawns, spawn.totalSpawns)
                        end
                        found = true
                        break
                    end
                end
            end
            if found then break end
        end
        checked = checked + 1
        if not found then
            failures = failures + 1
            print(name .. " waypoint " .. i .. " has no matching target spawn")
        end
    end
end
assert(failures == 0, failures .. " failures in " .. checked .. " waypoints")
print(checked .. " matching destroy waypoints across 7 squadrons")

-- Isolate the journal and event dispatcher, keeping the real eligibility check
-- and counting logic. A non-target must never advance a partial mission.
env.SpaceQuestLogic.new = schema.new
loadData("SpaceDestroyScreenplay")
local notify = env.SpaceDestroyScreenplay.notifyDestroyedShip
local yes = function() return true end
local noop = function() end
local player = {isPlayerCreature = yes, getObjectID = function() return 100 end, playEffect = noop}
env.SceneObject = function(o) return o end
env.CreatureObject = env.SceneObject
env.ShipAiAgent = env.SceneObject
env.SpaceHelpers = {activateSpaceQuestTask = noop, sendQuestProgess = noop, sendQuestUpdate = noop,
                    clearQuestWaypoints = noop, completeSpaceQuestTask = noop}
local function ship(name)
    return {isShipAiAgent = yes, getShipAgentTemplateName = function() return name end}
end
local function exercise(name, agents, excluded)
    local quest = env["destroy_" .. name]
    local key, count, wins = "100:" .. quest.className .. ":killCount", 0, 0
    env.readData = function(k) assert(k == key) return count end
    env.writeData = function(k, n) assert(k == key) count = n end
    env.deleteData = function(k) assert(k == key) count = 0 end
    env.createEvent = function(_, class, method, p)
        assert(class == quest.className and method == "completeQuest" and p == player)
        wins = wins + 1
    end
    for i = 1, quest.killsRequired do
        assert(notify(quest, player, ship(excluded)) == 0 and count == i - 1 and wins == 0, name)
        local result = notify(quest, player, ship(agents[(i-1) % #agents + 1]))
        if i < quest.killsRequired then assert(result == 0 and count == i and wins == 0, name)
        else assert(result == 1 and count == 0 and wins == 1, name) end
    end
end
exercise("naboo_imperial_2", {"reb_xwing_cadet_tier1"}, "rogue_droid_fighter_tier1_naboo")
exercise("naboo_rebel_2", journalTargets.naboo_rebel_2, "imp_tie_bomber_tier1_naboo")
exercise("tatooine_rebel_3", journalTargets.tatooine_rebel_3, "imp_tie_bomber_tier1_tatooine")
exercise("tatooine_privateer_2", {"blacksun_marauder_tier1", "blacksun_bomber_s01_tier1",
    "blacksun_fighter_s03_tier1", "blacksun_ace_s04_tier1"}, "bestine_pirate_tier1")
assert(env.destroy_corellia_privateer_13a.killsRequired == 5)
exercise("corellia_privateer_13a", {"nym_enforcer_tier2", "nym_bomber_tier2"}, "nym_lieutenant_tier2")
print("PASS five destroy observers, positive and negative targets and completion")
