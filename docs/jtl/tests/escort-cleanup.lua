-- SWG-075. Run from SWGEmu-Solo with Lua 5.3.
SpaceQuestLogic = { new = function(_, t) return t end }
function registerScreenPlay() end
dofile("MMOCoreORB/bin/scripts/screenplays/space/SpaceEscortScreenplay.lua")
local quest = SpaceEscortScreenplay
quest.className = "escort_vortex_mission_2"
local data, objects, removed, scheduled
local function key(id, field) return id .. ":" .. quest.className .. ":" .. field .. ":" end
local wave = "42" .. quest.className .. ":attackShips:"
function readData(k) return data[k] or 0 end
function deleteData(k) data[k] = nil end
deleteStringData, deleteStringVectorSharedMemory = deleteData, deleteData
function readStringVectorSharedMemory(k) return data[k] or {} end
function getSceneObject(id) return objects[id] end
function SceneObject(p) return assert(p) end
CreatureObject, ShipObject, ShipAiAgent = SceneObject, SceneObject, SceneObject
function dropObserver() end
function createEvent(delay, class, method, ship)
    assert(delay == 2000 and class == "SpaceHelpers" and method == "delayedDestroyShipAgent")
    assert(not scheduled[ship.id], "duplicate removal")
    scheduled[ship.id] = true
end

local function ship(id)
    return {
        id = id, getObjectID = function() return id end,
        getMissionOwnerID = function() return 42 end,
        setHyperspacing = function(self, flag) self.leaving = flag end,
        getSpawnPointInFrontOfShip = function() return {1,2,3} end,
        setPosition = function(self) assert(self.leaving) end
    }
end
local player, escort, attacker = ship(42), ship(60), ship(70)
function player:removeSpaceMissionObject(id, flush)
    assert(not removed[id], "duplicate marker removal")
    if flush then assert(id == 60 and removed[70] and removed[71]) end
    removed[id] = true
end
local function setup()
    data, removed, scheduled = {}, {}, {}
    objects = {[42]=player, [60]=escort, [70]=attacker} -- 71 already despawned
    data[key(42, "escortID")] = 60
    data[key(60, "escortShipProgress")] = 1
    data[key(60, "startingPoint")] = "start"
    for _, id in ipairs({60, 70, 71}) do data[key(id, "escorterID")] = 42 end
    data[wave] = {"70", "71"}
end
for _, mode in ipairs({"success", "reset", "gone", "destroyed"}) do
    setup()
    if mode == "success" then quest:removeEscortShip(escort) end
    if mode == "gone" then objects[60] = nil end
    if mode == "destroyed" then quest:removeAttackShips(escort) end
    quest:despawnShips(player)
    -- Late callbacks must not revive progress, pay a kill or queue removal again.
    quest:assignEscortPoints(escort)
    quest:removeEscortShip(escort)
    quest:notifyAttackShipDestroyed(attacker)
    assert(not next(data) and removed[60] and scheduled[70] and not scheduled[71], mode)
    assert((scheduled[60] == true) == (mode == "success" or mode == "reset"), mode)
end
setup()
data[key(42, "escortID")] = 99
quest:removeEscortShip(escort)
assert(data[key(42, "escortID")] == 99 and data[wave] and not scheduled[70])
print("PASS escort cleanup, missing ships, late callbacks and next-round isolation")
