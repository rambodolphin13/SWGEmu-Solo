-- Run from SWGEmu-Solo with Lua 5.3. Exercise both master missions using
-- simulated ship destruction events and the actual Kessel screenplay.
local player, _, resetFlags = assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
resetFlags()
local data, ships, events, nextId = {}, {}, {}, 100
local markers
local function noop() end
local function yes() return true end
function readData(key) return data[key] or 0 end
function writeData(key,value) data[key]=value end
function deleteData(key) data[key]=nil end
function getSceneObject(id) return ships[id] end
function getRandomNumber(low) return low end
function createEvent(delay,class,callback,who,arg)
    assert(who==player)
    events[callback]={delay=delay,class=class,arg=arg}
end
SHIPAGENTDESPAWNED="shipAgentDespawned"
function createObserver(kind,class,callback,ship)
    assert(kind==SHIPAGENTDESPAWNED and not ship.onDespawn)
    ship.onDespawn=function() assert(_G[class][callback](_G[class],ship)==1) end
end
local function despawn(ship)
    ships[ship.id]=nil
    if ship.onDespawn then ship.onDespawn() end
end
function spawnShipAgent(name,zone,x,z,y)
    assert(zone=="space_light1")
    nextId=nextId+1
    local ship={id=nextId, name=name, isShipAiAgent=yes, setGuardPatrol=noop,
        setMinimumGuardPatrol=noop, setMaximumGuardPatrol=noop}
    function ship:getObjectID() return self.id end
    function ship:getZoneName() return zone end
    function ship:getShipAgentTemplateName() return self.name end
    function ship:setMissionOwner(owner) self.owner=owner end
    function ship:getMissionOwnerID() return self.owner:getObjectID() end
    function ship:setDespawnOnNoPlayerInRange(value) self.autoDespawn=value end
    ships[nextId]=ship
    return ship
end
ShipAiAgent=SceneObject
local pilotShip={isShipObject=yes}
function pilotShip:getWorldPositionX() return self.x end
function pilotShip:getWorldPositionZ() return self.z end
function pilotShip:getWorldPositionY() return self.y end
function player:getRootParent() return pilotShip end
function player:completeJournalQuest(key)
    assert(self.quests[key]=="active")
    self.quests[key]="complete"
end
player.isPlayerCreature=yes
player.playEffect,player.playMusicMessage,player.removeQuestMission=noop,noop,noop
function player:addSpaceMissionObject(id,notify)
    assert(not markers[id] and notify)
    markers[id]=true
end
function player:removeSpaceMissionObject(id,notify)
    assert(markers[id] and notify)
    markers[id]=nil
end
SpaceHelpers.completeSpaceQuestTask,SpaceHelpers.activateSpaceQuestTask=noop,noop
SpaceHelpers.sendQuestUpdate,SpaceHelpers.sendQuestProgess,SpaceHelpers.sendQuestSuccess=noop,noop,noop
SpaceHelpers.playSpaceQuestVictoryMusic=noop
function SpaceHelpers:delayedDestroyShipAgent(ship)
    assert(ships[ship.id]==ship)
    despawn(ship)
end

local function begin(q)
    data,ships,events,markers={},{},{},{}
    local key="spacequest/destroy/"..q.questName
    player.planet="space_light1"
    player.quests={[key]="active"}
    return key,"42:"..q.className..":"
end

local function finish(q,key)
    local event=assert(events.completeQuest)
    assert(event.delay==200 and event.class==q.className)
    q:completeQuest(player,event.arg)
    assert(player:isJournalQuestComplete(key))
end

local function sweep(q)
    local key,prefix=begin(q)
    player.credits=0
    assert(q.killsRequired==30 and q.creditReward==10000)
    local wrong=spawnShipAgent("unrelated",player.planet)
    assert(q:notifyDestroyedShip(player,wrong)==0)
    local valid=spawnShipAgent(q.shipTypes[1],player.planet)
    player.planet="space_lok"
    assert(q:notifyDestroyedShip(player,valid)==0)
    assert(readData(prefix.."killCount")==0,"out-of-sector fighter counted")
    player.planet=q.questZone
    for i=1,30 do
        local agent=spawnShipAgent(q.shipTypes[(i-1)%#q.shipTypes+1],player.planet)
        assert(q:notifyDestroyedShip(player,agent)==(i==30 and 1 or 0))
        if i<30 then
            assert(readData(prefix.."killCount")==i and not events.completeQuest)
        end
    end
    finish(q,key)
    assert(player.credits==10000,"missing sweep payment")
    q:completeQuest(player,"true")
    assert(player.credits==10000,"duplicate sweep payment")
end

local function corvette(q)
    local key,prefix=begin(q)
    local anchor=q.spawnAnchor
    pilotShip.x,pilotShip.z,pilotShip.y=anchor.x+1501,anchor.z,anchor.y
    q:checkRendezvousDistance(player)
    assert(readData(prefix.."corvetteID")==0 and events.checkRendezvousDistance)
    pilotShip.x=anchor.x+1500
    q:checkRendezvousDistance(player)
    local first=assert(ships[readData(prefix.."corvetteID")])
    assert(first.owner==player and readData(prefix.."escortCount")==2)
    local dwell=events.hyperspaceOutCorvette
    assert(dwell.delay==2700000 and dwell.arg==tostring(first.id))
    q:hyperspaceOutCorvette(player,dwell.arg)
    assert(not ships[first.id] and not markers[first.id] and readData(first.id..":QuestOwner")==0)
    q:trySpawnCorvette(player)
    local recheck=assert(events.spawnCheckEvent)
    assert(readData(prefix.."corvetteID")==0 and recheck.delay==90000)
    for i=1,2 do
        local escort=assert(ships[readData(prefix.."escort:"..i)])
        assert(not escort.autoDespawn and readData(escort.id..":destroyDisabledOverrideMs")==90000)
        despawn(escort)
        assert(readData(escort.id..":destroyDisabledOverrideMs")==0)
    end
    pilotShip.x=anchor.x+1501
    q:spawnCheckEvent(player,recheck.arg)
    assert(readData(prefix.."corvetteID")==0,"recheck bypassed rendezvous range")
    pilotShip.x=anchor.x+1500
    q:checkRendezvousDistance(player)
    local target=assert(ships[readData(prefix.."corvetteID")])
    assert(target.id~=first.id and readData(target.id..":QuestOwner")==42)
    q:hyperspaceOutCorvette(player,dwell.arg)
    assert(ships[target.id]==target and markers[target.id],"old dwell removed replacement")
    writeData(target.id..":QuestOwner",99)
    assert(q:notifyDestroyedShip(player,target)==0,"wrong owner counted")
    writeData(target.id..":QuestOwner",42)
    player.quests[key]=nil
    assert(q:notifyDestroyedShip(player,target)==0,"abandoned assignment counted")
    player.quests[key]="active"
    local convoy=spawnShipAgent(q.corvetteAgent,player.planet)
    assert(q:notifyDestroyedShip(player,convoy)==0,"ordinary convoy counted")
    assert(q:notifyDestroyedShip(player,first)==0,"expired encounter counted")
    player.planet="space_lok"
    assert(q:notifyDestroyedShip(player,target)==0,"out-of-sector corvette counted")
    player.planet=q.questZone
    assert(not events.completeQuest)
    local escorts={ships[readData(prefix.."escort:1")],ships[readData(prefix.."escort:2")]}
    assert(#escorts==2)
    assert(q:notifyDestroyedShip(player,target)==1)
    q:hyperspaceOutCorvette(player,events.hyperspaceOutCorvette.arg)
    assert(ships[target.id]==target,"dwell overlapped an accepted kill")
    despawn(target) -- ShipManager handles the kill even before completion runs.
    finish(q,key)
    assert(player.credits==10000,"final payment must wait for debrief")
    assert(readData(target.id..":kesselMasterCorvette")==0 and readData(prefix.."corvetteID")==0)
    assert(not next(markers) and ships[convoy.id]==convoy)
    for _,escort in ipairs(escorts) do
        assert(ships[escort.id]==escort and escort.autoDespawn,"lost extraction pursuit or cleanup")
        assert(readData(escort.id..":destroyDisabledOverrideMs")==90000)
        despawn(escort) -- Engine reports destruction or eventual no-player timeout.
    end
    assert(not next(data),"encounter data left behind after extraction")
end

local function abandon(q)
    for _,action in ipairs({"resetQuest","failQuest"}) do
        local key,prefix=begin(q)
        q:trySpawnCorvette(player)
        local first=assert(ships[readData(prefix.."corvetteID")])
        local dwell=events.hyperspaceOutCorvette
        if action=="failQuest" then
            despawn(first) -- Marker cleanup must work even when the ship is gone.
            despawn(ships[readData(prefix.."escort:1")])
        end
        q[action](q,player,"false")
        assert(not player.quests[key] and not next(markers) and not next(ships) and not next(data),action)
        player.quests[key]="active"
        q:trySpawnCorvette(player)
        local fresh=assert(ships[readData(prefix.."corvetteID")])
        q:hyperspaceOutCorvette(player,dwell.arg)
        assert(markers[fresh.id] and ships[fresh.id]==fresh and readData(prefix.."corvetteUp")==1)
        q:hyperspaceOutCorvette(player,events.hyperspaceOutCorvette.arg)
        q:trySpawnCorvette(player)
        local recheck=assert(events.spawnCheckEvent)
        q:resetQuest(player)
        assert(not next(ships) and not next(markers) and not next(data),"reset left escort group")
        player.quests[key]="active"
        q:spawnCheckEvent(player,recheck.arg)
        assert(not next(ships) and not next(data),"stale recheck spawned a replacement")

        q:trySpawnCorvette(player)
        local defeated=assert(ships[readData(prefix.."corvetteID")])
        assert(q:notifyDestroyedShip(player,defeated)==1)
        despawn(defeated)
        q:resetQuest(player)
        player.quests[key]="active"
        q:trySpawnCorvette(player)
        local replacement=assert(ships[readData(prefix.."corvetteID")])
        q:completeQuest(player,events.completeQuest.arg)
        assert(player.quests[key]=="active" and markers[replacement.id],"stale completion won new assignment")
        q:resetQuest(player)
        assert(not next(ships) and not next(markers) and not next(data))
    end
end

local function staleReferences(q)
    local _,prefix=begin(q)
    q:trySpawnCorvette(player)
    local target=assert(ships[readData(prefix.."corvetteID")])
    local foreign=assert(ships[readData(prefix.."escort:1")])
    local removed=assert(ships[readData(prefix.."escort:2")])
    local other={getObjectID=function() return 99 end}
    target:setMissionOwner(other)
    writeData(target.id..":QuestOwner",99)
    foreign:setMissionOwner(other)
    -- The engine can still resolve a removed ship before its despawn callback.
    function removed:getZoneName() return "" end
    q:resetQuest(player)
    assert(ships[target.id] and ships[foreign.id] and ships[removed.id],"reset touched an unrelated or removed ship")
    assert(readData(target.id..":QuestOwner")==99 and readData(target.id..":kesselMasterCorvette")==1)
    assert(readData(foreign.id..":destroyDisabledOverrideMs")==90000)
    assert(not next(markers) and readData(prefix.."escortCount")==0)
    despawn(removed)
    assert(readData(removed.id..":destroyDisabledOverrideMs")==0)
end

for _,side in ipairs({"imperial","rebel"}) do
    sweep(_G["destroy_master_"..side.."_1"])
    corvette(_G["destroy_master_"..side.."_2"])
    abandon(_G["destroy_master_"..side.."_2"])
    staleReferences(_G["destroy_master_"..side.."_2"])
    print("PASS",side,"30 kills, rendezvous, dwell, escort lock, credit, extraction, reset, failure, stale events")
end

-- Species IDs are provided by the engine. Distinct sentinels exercise all
-- three appearance paths independently of the server's numeric constants.
SPECIES_WOOKIEE,SPECIES_ITHORIAN=101,102
for side,faction in pairs({imperial="empire",rebel="rebel"}) do
    for species,form in pairs({[0]="necklace_ace_pilot_%s_%s",
            [101]="necklace_ace_pilot_%s_wke_%s",[102]="ith_necklace_ace_pilot_%s_%s"}) do
        for gender,suffix in pairs({[0]="m",[1]="f"}) do
            function player:getSpecies() return species end
            function player:getGender() return gender end
            player.inventory={items={}}
            _G["destroy_master_"..side.."_2"]:grantAcePilotReward(player)
            local item="object/tangible/wearables/necklace/"..form:format(faction,suffix)..".iff"
            assert(#player.inventory.items==1 and player.inventory.items[1]==item,item)
        end
    end
end
print("PASS twelve Ace necklace variants")
