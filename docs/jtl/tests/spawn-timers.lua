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

-- The Yavin gunboat takes at least an hour to appear on a normal server.
-- Capture the real scheduler's event and dispatch it with fake ship objects.
-- No production timer or spawn population is changed.
local gunboat, nextID, vessels = nil, 0, {}
local function noop() end
local function identity(value) return value end
local agent = {
    setDespawnOnNoPlayerInRange = noop, setFixedPatrol = noop,
    createSquadron = function(self, formation) assert(formation and self.id == 1) end,
    assignToSquadron = function(self, lead) assert(lead.id == 1 and self.id > 1) end,
    getObjectID = function(self) return self.id end,
    addFixedPatrolPoint = function(self, point)
        assert(point:match("^rebel_gun_boat_1_%d%d$"))
        self.points = self.points + 1
    end,
}
local env = {
    math = math, tostring = tostring, tonumber = tonumber,
    SHIP_SPAWN_SINGLE = 1, SHIP_SPAWN_SQUADRON = 2,
    SHIP_AI_FIXED_PATROL = 3, SHIP_SQUADRON_FORM_WEDGE = 4,
    ScreenPlay = {new = function(parent, t) return setmetatable(t, {__index = parent}) end},
    registerScreenPlay = noop, createObserver = noop, writeData = noop, writeStringData = noop,
    ShipAiAgent = identity, SceneObject = identity,
    getRandomNumber = function(low, high) assert(low <= high) return high end,
    spawnShipAgent = function(template, zone)
        assert(zone == "space_yavin4")
        nextID = nextID + 1
        local ship = setmetatable({id = nextID, points = 0, template = template}, {__index = agent})
        vessels[nextID] = ship
        return ship
    end,
}
assert(loadfile(base .. "space/spawning/space_spawner.lua", "t", env))()
assert(loadfile(base .. "space/spawning/space_yavin4_spawner.lua", "t", env))()
local yavin = env.SpaceYavin4Spawner
env.createEvent = function(ms, script, callback, _, index)
    local row = yavin.shipSpawns[tonumber(index)]
    if row.spawnName == "rebel_gun_boat_1" then
        assert(ms == row.maxRespawn * 1000 and ms >= 3600000)
        assert(script == yavin.screenplayName and callback == "spawnShipSquadron")
        assert(not gunboat)
        gunboat = function() yavin[callback](yavin, nil, index) end
    end
end
yavin:populateSpawns()
assert(gunboat, "missing Yavin gunboat event")()
assert(#vessels == 6 and vessels[1].template == "reb_gunboat_tier3")
for _, ship in ipairs(vessels) do assert(ship.points == 5) end
print("PASS Yavin gunboat, five escorts and five patrol points per ship (simulated dispatch)")
