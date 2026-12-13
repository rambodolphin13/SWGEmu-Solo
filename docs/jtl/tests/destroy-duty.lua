-- Run from the server checkout. Use the real wave, round and boss callbacks.
local function noop() end
SpaceQuestLogic = {new=function(_, t) return t end}
registerScreenPlay = noop
dofile("MMOCoreORB/bin/scripts/screenplays/space/SpaceDutyDestroyScreenplay.lua")
local q = SpaceDutyDestroyScreenplay
q.totalWaves, q.totalRounds, q.totalLevels, q.creditReward = 2, 2, 2, 100
local data, ids, paid, events, removed = {}, {}, 0, 0, 0
local prefix = "42:" .. q.className .. ":"
function readData(k) return data[k] or 0 end
function writeData(k,v) data[k]=v end
function deleteData(k) data[k]=nil end
function readStringVectorSharedMemory(k) assert(k=="42"..q.className..":attackShips:") return ids end
function writeStringVectorSharedMemory(_, v) ids=v end
function deleteStringVectorSharedMemory() ids={} end
function getSceneObject(id) if id==42 then return id end end
function SceneObject(id)
    return {getObjectID=function() return id end,isPlayerCreature=function() return id==42 end,
            getMissionOwnerID=function() return 42 end,sendSystemMessage=noop,playEffect=noop,playMusicMessage=noop,
            removeSpaceMissionObject=function() removed=removed+1 end}
end
CreatureObject,ShipAiAgent=SceneObject,SceneObject
function LuaStringIdChatParameter() return {setDI=noop,setTO=noop,_getObject=noop} end
function createEvent() events=events+1 end
SpaceHelpers={isSpaceQuestActive=function() return true end,clearQuestWaypoint=noop,
              spaceCreditReward=function(_,owner,v) assert(owner==42) paid=paid+v end}
local function stale(callback,id)
    local before=events+paid+removed
    callback(q,id)
    assert(before==events+paid+removed,"unassigned or duplicate ship advanced duty")
end
local nextID=100
for level=1,2 do
    for round=1,2 do
        writeData(prefix.."CurrentWave:",1)
        for wave=1,2 do
            assert(readData(prefix.."CurrentWave:")==wave)
            nextID=nextID+2
            ids={tostring(nextID),tostring(nextID+1)}
            stale(q.notifyAttackShipDestroyed,nextID-1)
            q:notifyAttackShipDestroyed(nextID)
            stale(q.notifyAttackShipDestroyed,nextID)
            assert(#ids==1)
            q:notifyAttackShipDestroyed(nextID+1)
            stale(q.notifyAttackShipDestroyed,nextID+1)
        end
        assert(readData(prefix.."bossLevel:")==round-1,"boss must start after two rounds")
        assert(paid==(level-1)*1700+round*400,"round pay must reflect four unique kills")
    end
    deleteData(prefix.."bossLevel:")
    nextID=nextID+3
    ids={tostring(nextID),tostring(nextID+1)}
    q:notifyBossShipDestroyed(nextID)
    stale(q.notifyBossShipDestroyed,nextID)
    q:notifyBossShipDestroyed(nextID+1)
    stale(q.notifyBossShipDestroyed,nextID+1)
    assert(readData(prefix.."CurrentLevel:")==level%2)
end
-- Four 400-credit rounds, one 900-credit boss and one 7500-credit cycle bonus.
assert(paid==10000 and removed==20)
