-- Tier-one trainer integration. Run from the server repository with Lua 5.3.
local player, trainer, resetFlags = assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
local trace = os.getenv("JTL_TRACE")
local root = "MMOCoreORB/bin/scripts/screenplays/space/"
local function noop() end
player.increaseFactionStanding, player.doAnimation, player.playEffect = noop, noop, noop
ConvoScreen.setDialogTextStringId = function(self,value) self.leftDialog=value end
-- Run the actual mission callbacks with deterministic engine events and ships.
for _,kind in ipairs({"Patrol","Escort","Assassinate","Inspect","Recovery","SurpriseAttack"}) do
    dofile(root.."Space"..kind.."Screenplay.lua")
end
Logger={log=noop}
local data, events = {}, {}
function readData(k) return data[k] or 0 end
function writeData(k,v) data[k]=v end
function deleteData(k) data[k]=nil end
readStringData, writeStringData, deleteStringData = readData, writeData, deleteData
function readStringVectorSharedMemory(k) return data[k] or {} end
writeStringVectorSharedMemory = writeData
deleteStringVectorSharedMemory, cancelEvent, dropObserver = deleteData, noop, noop
function getRandomNumber(low) return low end
function getSceneObject(id) if id==42 then return player end end
function player:isPlayerCreature() return true end
player.removeSpaceMissionObject = noop
local function identity(ship) return ship end
ShipAiAgent, LuaShipObject, ShipObject = identity, identity, identity
function createEvent(_,class,method,p,arg)
    if method=="startQuest" or method=="completeQuest" or method=="spawnEscortShip" then
        table.insert(events,{class,method,p,arg})
    end
end
local function dispatch(q,method)
    local event=assert(table.remove(events,1),"missing "..method)
    assert(event[1]==q.className and event[2]==method,event[1].."."..event[2])
    if method~="spawnEscortShip" then q[method](q,event[3],event[4]) end
end
player.getRootParent, player.removeQuestMission = noop, noop
function player:completeJournalQuest(key)
    assert(self:isJournalQuestActive(key),key)
    self.quests[key]="complete"
end
SpaceHelpers.sendQuestUpdate, SpaceHelpers.sendQuestProgess = noop, noop
SpaceHelpers.completeSpaceQuestTask, SpaceHelpers.activateSpaceQuestTask = noop, noop
SpaceHelpers.isSpaceQuestTaskActive = SpaceHelpers.isSpaceQuestActive
local addWaypoint=player.addWaypoint
function player:addWaypoint(...)
    addWaypoint(self,...)
    return 900
end
function SpaceHelpers:clearQuestWaypoint() player.waypoints={} end
local function area(id) return {getObjectID=function() return id end} end
local ship={isPlayerShip=function() return true end,getPilot=function() return player end}
local function escort(q,side)
    if q.questType=="patrol" then
        for i=1,#q.patrolPoints do
            writeData(100+i..":"..q.className,i)
            q:notifyEnteredQuestArea(area(100+i),ship)
            if #events>0 and events[1][2]=="completeQuest" then dispatch(q,"completeQuest") break end
        end
        assert(player:isJournalQuestComplete("spacequest/patrol/"..q.questName))
        dispatch(side,"startQuest")
    end
    local class=side.className
    writeData("42"..class..":startPoint:",1)
    writeData("101:"..class,1)
    side:notifyEnteredQuestArea(area(101),ship)
    dispatch(side,"spawnEscortShip")
    local npc=area(200)
    function npc:isPlayerShip() return false end
    function npc:isShipAiAgent() return true end
    function npc:assignFixedPatrolPointsTable(route) self.route=route end
    npc.tauntPlayer=noop
    writeData("42:"..class..":escortID:",200)
    writeData("200:"..class..":escorterID:",42)
    writeStringData("200:"..class..":startingPoint:",side.escortPoints[1].patrolPointName)
    side:assignEscortPoints(npc)
    assert(#npc.route==#side.escortPoints-1 and #npc.route>0)
    for i,point in ipairs(npc.route) do
        local marker=assert(player.waypoints[1],point)
        local dest
        for _,p in ipairs(side.escortPoints) do if p.patrolPointName==point then dest=p end end
        assert(marker.x==dest.x and marker.y==dest.y,point.." "..marker.x.." vs "..dest.x.." count "..#player.waypoints)
        assert(#events==0,"escort completed early")
        side:notifyEnteredQuestArea(area(101+i),npc)
    end
    dispatch(side,"completeQuest")
end
local function finish(q,primaryLast)
    local group=q.assassinateSpawns
    assert(group.target and #q.targetPatrols>0)
    for i=0,#group.escorts do
        assert(#events==0,"target group credited early")
        local npc=area(300+i)
        function npc:getMissionOwnerID() return 42 end
        if i==(primaryLast and #group.escorts or 0) then writeData("300:"..q.className..":PrimaryTarget:",1) end
        q:notifyShipDestroyed(npc,ship)
    end
    dispatch(q,"completeQuest")
end
local routes = {
    {"Inquisition", "imperial/inquisition_squadron/barn_sinkko", "naboo"},
    {"Storm", "imperial/storm_squadron/akal_colzet", "tatooine"},
    {"BlackEpsilon", "imperial/black_epsilon_squadron/hakassha_sireen", "talus"},
    {"CrimsonPhoenix", "rebel/crimson_phoenix_squadron/da_la_socuna", "tatooine"},
    {"Vortex", "rebel/vortex_squadron/v3_fx", "naboo"},
    {"Havoc", "rebel/havoc_squadron/kreezo", "corellia"},
    {"Rsf", "neutral/rsf_squadron/dinge", "naboo"},
    {"Corsec", "neutral/corsec_squadron/rhea", "corellia"},
    {"Smuggler", "neutral/smuggler_squadron/dravis", "tatooine"},
}
function player:getExperience() return self.xp end
function player:getFactionStanding() return 1000 end
local function check(route,primaryLast)
    player.xp=1000000
    local name,path,planet=table.unpack(route)
    local faction,team,npc=path:match("([^/]+)/([^/]+)/(.+)")
    local tree="pilot_" .. (faction=="neutral" and faction or faction.."_navy")
    dofile(root.."squadrons/"..name.."SquadronScreenplay.lua")
    if name=="BlackEpsilon" then dofile(root.."squadrons/BlackEpsilonSquadronMissionScreenplay.lua") end
    local squad=_G[name.."SquadronScreenplay"]
    local t=trainer(npc,path)
    t.npc.doAnimation=noop
    data,events={},{}
    local flags=resetFlags()
    player.faction=faction=="imperial" and FACTIONIMPERIAL or faction=="rebel" and FACTIONREBEL or 0
    player.squadron=assert(_G[team:upper()],team)
    player.tier,player.planet,player.starts,player.credits=1,planet,0,0
    player.waypoints,player.quests,player.skills,player.inventory,player.datapad={},{},{[tree.."_novice"]=true},{items={}},{}

    -- Only the first two assignments and sufficient XP are staged.
    local function result(n, paid)
        local row=squad["QUEST_STRING_"..n]
        player.quests["spacequest/"..row.type.."/"..row.name]="complete"
        if paid then flags["42"..row.name..":reward"]="1" end
    end
    result(1,true) result("1_SIDE") result(2,true)
    local function log(key,s)
        local text=(s.leftDialog or ""):match(":(s_%w+)$") or s.id
        if trace then print("TRACE", name,key,s.id,text,player.credits,player.tier) end
    end
    local function open()
        local screen=t.handler:getInitialScreen(player,t.npc,t.template)
        local result=t.handler:runScreenHandlers(t.template,player,t.npc,0,screen)
        log("open",result)
        return result
    end
    local third=squad.QUEST_STRING_3
    local fourth=squad.QUEST_STRING_4
    local missions={}
    for _,row in ipairs({third,squad.QUEST_STRING_3_SIDE,fourth}) do
        local q=assert(_G[row.type.."_"..row.name] or (name=="Smuggler" and row==fourth and assassinate_tatooine_privateer_4),row.name)
        missions[row]=q
    end
    local function pick(screen, key)
        for i,o in ipairs(screen.options) do
            if key==o[2] or key==i then
                if trace and not primaryLast then print("OPTION",name,player.tier,screen.id,i-1,o[1]) end
                local result=t.handler:runScreenHandlers(t.template,player,t.npc,i-1,t.template:getScreen(o[2]))
                log(i-1,result)
                return result
            end
        end
        error(screen.id.." lacks "..key)
    end
    local s=open()
    for n=1,2 do
        if s.id=="more_training" then
            s=pick(s,1)
            s=open()
        end
    end
    if s.id=="excellent_work2" then
        if name=="Havoc" or name=="Corsec" then s=pick(s,1) end
        s=pick(s,1)
    end
    assert(player:isJournalQuestActive("spacequest/"..third.type.."/"..third.name),"no third "..s.id)
    escort(missions[third],missions[squad.QUEST_STRING_3_SIDE])
    assert(player.tier==1,"premature tier advancement")
    s=open()
    if player.credits==0 then
        s=pick(s,1)
        s=open()
    end
    assert(player.credits==500,player.credits)
    if s.id=="more_training" then s=pick(s,1) s=open() end
    s=pick(s,name=="Rsf" and 2 or 1)
    if s.id=="enough_of_this" then s=pick(s,1) end
    assert(player:isJournalQuestActive("spacequest/"..fourth.type.."/"..fourth.name),"no fourth "..s.id)
    finish(missions[fourth],primaryLast)
    assert(player.tier==1,"premature tier advancement")
    s=open()
    assert(player.credits==1500)
    for i=1,7 do
        if s.options[1] and (s.options[1][2]=="what_now" or s.options[1][2]=="go_to_tier2") then s=pick(s,1) end
        if s.id=="missions_complete" and name=="Rsf" then s=pick(s,1) end
        if not (s.options[1] and s.options[1][2]:find("train_player_")) then break end
        s=pick(s,1)
        if player.tier==1 then s=open() end
    end
    s=open()
    if #s.options>0 then s=pick(s,#s.options) end
    if name=="Smuggler" then s=pick(pick(s,1),1) end
    local nextNpc={Inquisition="fa_zoll",Storm="oberhaur",BlackEpsilon="prisk_kith_vys",
        CrimsonPhoenix="eker",Vortex="vrovel",Havoc="viopa",Corsec="rikkh",Rsf="kaydine",Smuggler="talon_karrde"}
    assert(player.tier==2 and SpaceHelpers:hasCompletedPilotTier(player,tree:sub(7),1))
    assert(#player.waypoints==1 and player.waypoints[1].name=="@npc_spawner_n:"..nextNpc[name],"wrong waypoint")
    open()
    assert(player.credits==1500 and player.tier==2 and #player.waypoints==1,"duplicate on revisit")
    local second=nextNpc[name]
    local secondPath={Corsec="rikkh",Rsf="kaydine",Havoc="viopa",Smuggler="talon_karrde_pilot"}
    t=trainer(second,secondPath[name] and faction.."/"..team.."/"..secondPath[name] or path)
    t.npc.doAnimation=noop
    player.planet=player.waypoints[1].planet
    local fifth=assert(squad.TIER2_QUEST_STRING_1)
    local key="spacequest/"..fifth.type.."/"..fifth.name
    -- The payout journal can be the final leg of a chain.
    local firstLeg={
        Rsf="spacequest/assassinate/naboo_privateer_tier2_1a",
        Vortex="spacequest/escort/vortex_mission_1",
        Smuggler="spacequest/patrol/tat_priv_quest_trans",
    }
    key=firstLeg[name] or key
    local starts=player.starts
    player.xp=(name=="Storm" or name=="Corsec" or name=="Havoc") and 60000 or 0
    s=open()
    -- Some trainers teach one skill before offering the story. Others
    -- close the introduction and expect the pilot to speak to them again.
    for i=1,16 do
        if player:isJournalQuestActive(key) then break end
        if #s.options==0 then
            player.xp=0
            s=open()
        else
            s=pick(s,1)
        end
    end
    assert(player:isJournalQuestActive(key) and player.starts==starts+1,key)
    if name=="Storm" or name=="Corsec" or name=="Havoc" then
        assert(player:hasSkill(tree.."_starships_02"),"missing first Tier 2 lesson")
    end
    assert(player.credits==1500 and player.tier==2)
    if primaryLast then print(name,second,key) end
end
for _,route in ipairs(routes) do
    check(route,false)
    check(route,true)
end
print("PASS 9 squadrons, both kill orders, rewards, lessons, referrals and Tier 2 assignments")
