-- SWG-067. Run from the Solo checkout. Exercise the real sampler and duty callbacks.
local function noop() end
Logger = {log = noop}
package.loaded["managers.object.object_manager"] = {}
package.loaded["utils.logger"] = Logger
local scripts = "MMOCoreORB/bin/scripts/"
dofile(scripts .. "utils/space_helpers.lua")
SpaceQuestLogic = {new = function(_, t) return t end}
registerScreenPlay = noop
dofile(scripts .. "screenplays/space/SpaceDutyDestroyScreenplay.lua")
local duty = SpaceDutyDestroyScreenplay
duty.questZone, duty.questType, duty.questName = "space_naboo", "destroy_duty", "naboo_rebel_6"
duty.minDistance, duty.maxDistance = 12500, 17500
local active, draws, failCount, area, waypoint, observers, state, failure
local x, z, y
local player, ghost, region = {}, {}, {}
function player:getObjectID() return 42 end
function player:getZoneName() return duty.questZone end
function player:getPlayerObject() return ghost end
function player:getWorldPositionX() return x end
function player:getWorldPositionZ() return z end
function player:getWorldPositionY() return y end
player.getRootParent, player.playEffect, player.sendSystemMessage = noop, noop, noop
function region:getObjectID() return 71 end
function region:isActiveArea() return true end
function region:destroyObjectFromWorld() area = nil end
function getSceneObject(id) if id == 71 and area then return region end end
function SceneObject(obj) return obj end
CreatureObject, PlayerObject, getHashCode = SceneObject, SceneObject, SceneObject
function LuaStringIdChatParameter() return {setTO=noop, _getObject=noop} end
function readData(k) return state[k] or 0 end
function writeData(k,v) state[k]=v end
function deleteData(k) state[k]=nil end
function readStringVectorSharedMemory() return {} end
deleteStringVectorSharedMemory, setQuestStatus = noop, noop
function hasObserver(_,_,name) return observers[name] end
function createObserver(_,_,name) observers[name]=true end
function dropObserver(_,_,name) observers[name]=nil end
function SpaceHelpers:isSpaceQuestActive() return active end
function SpaceHelpers:failSpaceQuest(_,_,_,notify)
    assert(notify and active)
    active, failCount = false, failCount + 1
end
SpaceHelpers.isSpaceQuestComplete, SpaceHelpers.isInYacht = noop, noop
SpaceHelpers.completeSpaceQuestTask, SpaceHelpers.activateSpaceQuestTask = noop, noop
SpaceHelpers.sendQuestProgess, SpaceHelpers.activateSpaceQuest = noop, noop
function SpaceHelpers:clearQuestWaypoint() waypoint=nil end
function spawnSpaceActiveArea(zone, _, ax, az, ay, radius)
    assert(zone == duty.questZone and radius == 200)
    if failure == "spawn" then return nil end
    area = {x=ax, z=az, y=ay}
    return region
end
function ghost:addWaypoint(zone, _, _, wx, wz, wy)
    assert(zone == duty.questZone and area.x == wx and area.z == wz and area.y == wy)
    if failure == "waypoint" then return 0 end
    waypoint = area
    return 72
end
-- Always draw toward negative Z so the sampler exhausts its 100 attempts at the center.
math.random = function() return 0 end
function getRandomNumber(_, hi) draws = draws + 1 return hi end
local function reset(px, pz, py, fault)
    active, draws, failCount, area, waypoint = true, 0, 0, nil, nil
    observers, state, failure = {}, {}, fault
    x, z, y = px, pz, py
end
local function checkPoint(lo, hi)
    assert(active and failCount == 0 and area and waypoint == area and observers.notifyEnteredQuestArea)
    local distance = math.sqrt((area.x-x)^2 + (area.z-z)^2 + (area.y-y)^2)
    assert(distance >= lo and distance <= hi, distance)
    for _, v in pairs(area) do assert(math.abs(v) < 7500, v) end
end
reset(0, 0, 0)
duty:startQuest(player)
assert(draws == 100 and observers.enteredZone)
checkPoint(12500, 17500)
reset(-5200, -7260, 1820)
duty:getTargetLocation(player, "true")
assert(draws == 100)
checkPoint(12500, 17500)
reset(0, 0, 0)
duty:getTargetLocation(player, "false")
assert(draws == 1 and math.abs(area.x) < 1e-9 and area.z == -2500 and area.y == 0)
checkPoint(1500, 2500)
reset(7300, -7350, 7200)
duty:getTargetLocation(player, "false")
assert(draws == 100)
checkPoint(1500, 2500)
for _, fault in ipairs({"spawn", "waypoint", "impossible"}) do
    reset(0, 0, 0, fault)
    if fault == "impossible" then duty.minDistance = 15000 end
    duty:startQuest(player)
    assert(not active and failCount == 1 and not area and not waypoint, fault)
    assert(not next(observers) and not next(state), "leaked duty state: " .. fault)
    duty:getTargetLocation(player, "false")
    assert(draws == 100 and failCount == 1)
end
print("destroy duty position: 7 cases passed")
