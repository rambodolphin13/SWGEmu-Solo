-- Run from the SWGEmu-Solo root with Lua 5.3. Load only the configuration
-- tables, including the Black Epsilon override in the server's load order.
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
for _, zone in ipairs({"Corellia", "Naboo", "Tatooine"}) do
    loadData("spawning/space_" .. zone:lower() .. "_spawner")
    local spawner = assert(env["Space" .. zone .. "Spawner"])
    zones[spawner.spaceZone] = spawner.shipSpawns
end
local checked, failures = 0, 0
for _, name in ipairs({"corellia_privateer_2", "tatooine_imperial_2", "corellia_imperial_2",
                       "naboo_imperial_2", "naboo_rebel_2", "tatooine_privateer_2", "tatooine_rebel_3"}) do
    local quest = assert(env["destroy_" .. name])
    local targets, seen = {}, {}
    for _, agent in ipairs(quest.shipTypes) do targets[agent] = true end
    assert(#quest.shipLocations > 0, name)
    for i, point in ipairs(quest.shipLocations) do
        local found = false
        for _, spawn in ipairs(assert(zones[quest.questZone])) do
            if spawn.x == point.x and spawn.z == point.z and spawn.y == point.y
                and spawn.spawnType == env.SHIP_SPAWN_SINGLE and spawn.totalSpawns > 0 then
                for _, agent in ipairs(spawn.shipSpawns) do
                    if targets[agent] then
                        assert(not seen[spawn.spawnName], "duplicate location in " .. name)
                        seen[spawn.spawnName] = true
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
