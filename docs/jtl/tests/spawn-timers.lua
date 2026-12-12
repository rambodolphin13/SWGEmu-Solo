-- From the SWGEmu-Solo root, run lua5.3 docs/jtl/tests/spawn-timers.lua.
-- The spawner passes these bounds directly to getRandomNumber at startup
-- and on respawn. Read the registered zone tables without starting a server.
local base = "MMOCoreORB/bin/scripts/screenplays/"
local zones, checked, failures = 0, 0, {}

local function includeFile(path)
    local zone = path:match("^space/spawning/(space_%w+)_spawner%.lua$")
    if not zone then return end

    local env = {SpaceSpawnerScreenPlay = {new = function(_, data) return data end}}
    local spawner
    env.registerScreenPlay = function(name)
        spawner = assert(env[name], name)
    end
    assert(loadfile(base .. path, "t", env))()
    assert(spawner and spawner.spaceZone == zone, "Missing spawner for " .. zone)
    assert(#spawner.shipSpawns > 0, "No ship spawns for " .. zone)
    zones = zones + 1
    for index, spawn in ipairs(spawner.shipSpawns) do
        checked = checked + 1
        local low, high = spawn.minRespawn, spawn.maxRespawn
        if type(low) ~= "number" or type(high) ~= "number"
            or low <= 0 or low > high or low % 1 ~= 0 or high % 1 ~= 0 then
            failures[#failures + 1] = ("%s/%s: minRespawn=%s maxRespawn=%s"):format(
                zone, spawn.spawnName or index, tostring(low), tostring(high))
        end
    end
end

assert(loadfile(base .. "space/spawning/screenplays.lua", "t", {includeFile = includeFile}))()
assert(zones >= 10, "Expected all ten space zones")
assert(#failures == 0, table.concat(failures, "\n"))
print(("PASS: %d spawn timers across %d space zones"):format(checked, zones))
