-- Run from the checkout root. Launch notifies before the ship becomes the parent.
SpaceQuestLogic = {new = function(_, t) return t end}
function registerScreenPlay() end
dofile("MMOCoreORB/bin/scripts/screenplays/space/SpaceRecoveryScreenplay.lua")
local q = SpaceRecoveryScreenplay
q.questName, q.questType, q.questZone = "probe", "recovery", "space_corellia"
local active, settled, traveled, zone = true, false, false, q.questZone
local events, updates = {}, {}
function getHashCode(name) return name end
function SceneObject()
    return {getZoneName=function() return zone end, getObjectID=function() return 42 end}
end
function CreatureObject()
    return {getPlayerObject=function() return 42 end,
            sendSystemMessage=function(_, msg) table.insert(updates, msg) end}
end
function createEvent(delay, class, method, player)
    assert(class == q.className and player == 42)
    table.insert(events, method)
end
SpaceHelpers = {
    isSpaceQuestActive=function() return active end,
    isSpaceQuestTaskComplete=function() return traveled end,
    isInYacht=function() return not settled end,
    completeSpaceQuestTask=function(_, _, _, _, task) assert(task == 0) traveled = true end,
    activateSpaceQuestTask=function(_, _, _, _, task) assert(task == 1) end
}
assert(q:enteredZone(42, nil, zone) == 0 and not traveled)
assert(events[1] == "checkRecoveryArrival")
local check = q[events[1]]
check(q, 42)
assert(not traveled, "yacht accepted")
settled, active = true, false
check(q, 42)
assert(not traveled, "aborted quest advanced")
active, zone = true, "space_lok"
check(q, 42)
assert(not traveled, "wrong zone advanced")
zone = q.questZone
check(q, 42)
check(q, 42)
assert(traveled and #updates == 1 and updates[1] == "@spacequest/recovery/probe:arrival_phase_1")
assert(#events == 2 and events[2] == "spawnRecoveryShip")
assert(q:enteredZone(42, nil, "corellia") == 1 and events[3] == "failQuest")
