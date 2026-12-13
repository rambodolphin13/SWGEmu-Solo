-- Run with Lua 5.3 from SWGEmu-Solo. Journal completions and prior skills are staged.
local player, trainer, reset = assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/"
for _,kind in ipairs({"Assassinate","Battle","Delivery","DeliveryNoPickup","Escort","Inspect","Patrol","Recovery","Rescue","SurpriseAttack","Survival"}) do
    dofile(root.."Space"..kind.."Screenplay.lua")
end
local routes = {
    {"Storm","imperial/storm_squadron/akal_colzet","denner","yavin4"},
    {"BlackEpsilon","imperial/black_epsilon_squadron/hakassha_sireen","haymir_rendundi","yavin4"},
    {"Inquisition","imperial/inquisition_squadron/barn_sinkko","vrke","naboo"},
    {"CrimsonPhoenix","rebel/crimson_phoenix_squadron/da_la_socuna","arnecio_ulvaw_op","dathomir"},
    {"Vortex","rebel/vortex_squadron/v3_fx","ezkiel","dantooine"},
    {"Havoc","rebel/havoc_squadron/aqzow","aqzow","yavin4"},
    {"Corsec","neutral/corsec_squadron/ramna","ramna","lok"},
    {"Rsf","neutral/rsf_squadron/dulios","dulios","naboo"},
    {"Smuggler","neutral/smuggler_squadron/beissa","beissa","tatooine"}
}
local fourth={
    Storm={"kilnstrider","kilnstrider","endor"},
    BlackEpsilon={"insurgent","hakassha_sireen","dantooine"},
    Inquisition={"jace_yiaso","barn_sinkko","naboo"},
    CrimsonPhoenix={"ufwol","da_la_socuna","rori"},
    Vortex={"extok_evin","v3_fx","talus"},
    Havoc={"warvog_arkon","arkon","lok"},
    Corsec={"adwan_turoldine","turoldine","dantooine"},
    Rsf={"diness_imler","dinge","naboo"},
    Smuggler={"nirame_sakute","dravis","dathomir"}
}
local function noop() end
player.increaseFactionStanding,player.doAnimation,player.playEffect=noop,noop,noop
function player:getFactionStanding() return 1000 end
function ConvoScreen:setDialogTextStringId(value) self.leftDialog=value end
cancelEvent,player.getRootParent,player.removeQuestMission=noop,noop,noop
function getSceneObject(id) if id==42 then return player end end
-- Tier 3 lessons are mission rewards. Only Turoldine's Tier 4 lesson needs XP.
function player:getExperience() return self.training and 1000000 or 0 end
Logger={log=noop}
deleteStringData,writeData=noop,noop
function readStringData() return "" end
SpaceHelpers.completeSpaceQuestTask,SpaceHelpers.activateSpaceQuestTask=noop,noop
function player:isJournalQuestTaskComplete() return false end
if ... == "fixture" then return player,trainer,reset,routes end
local function check(name,path,npc,planet)
    local faction,team=path:match("([^/]+)/([^/]+)/")
    local tree="pilot_"..(faction=="neutral" and faction or faction.."_navy")
    dofile(root.."squadrons/"..name.."SquadronScreenplay.lua")
    if name=="BlackEpsilon" then dofile(root.."squadrons/BlackEpsilonSquadronMissionScreenplay.lua") end
    if name=="Storm" then
        dofile(root.."squadrons/StormSquadronTier3Screenplay.lua")
        dofile(root.."squadrons/StormSquadronTier4Screenplay.lua")
    end
    local squad=_G[name.."SquadronScreenplay"]
    local t=trainer(npc,path)
    t.npc.doAnimation=noop
    local flags=reset()
    player.faction=faction=="imperial" and FACTIONIMPERIAL or faction=="rebel" and FACTIONREBEL or 0
    player.squadron=assert(_G[team:upper()])
    player.tier,player.planet,player.starts,player.credits=3,planet,0,0
    player.waypoints,player.quests,player.skills,player.inventory,player.datapad={},{},{[tree.."_novice"]=true},{items={}},{}
    for rank=1,3 do
        for _,branch in ipairs({"starships","weapons","procedures","droid"}) do
            if rank<3 or branch~="droid" then player.skills[tree.."_"..branch.."_0"..rank]=true end
        end
    end
    for key,row in pairs(squad) do
        if key:match("^TIER3_QUEST_STRING_[1234]") and row.type then
            player.quests["spacequest/"..row.type.."/"..row.name]="complete"
            if not key:match("STRING_4") then flags["42"..row.name..":reward"]="1" end
        end
    end
    local function open()
        local screen=t.handler:getInitialScreen(player,t.npc,t.template)
        return t.handler:runScreenHandlers(t.template,player,t.npc,0,screen)
    end
    local s=open()
    local option=assert(s.options[1])
    local nextScreen=t.template:getScreen(option[2])
    assert(player.tier==3 and not player.skills[tree.."_droid_03"])
    assert(option[2]:match("train_droid") or option[2]:match("train_programming"),option[2])
    t.handler:runScreenHandlers(t.template,player,t.npc,0,nextScreen)
    assert(player.tier==4 and player.skills[tree.."_droid_03"])
    -- The fourth mission may award items only. Reopening must never pay again.
    local paid=player.credits
    t.handler:runScreenHandlers(t.template,player,t.npc,0,nextScreen)
    assert(player.tier==4 and player.credits==paid,name.." repeated final lesson")
    open()
    assert(player.tier==4 and player.credits==paid)
    local mobile,convo,zone=table.unpack(fourth[name])
    t=trainer(mobile,faction.."/"..team.."/"..convo)
    player.planet=zone
    s=open()
    if name=="Corsec" then
        assert(s.id=="initial_briefing")
        assert(t.template:getScreen("dont_we_all"))
        -- CorSec requires one Tier 4 lesson before the first patrol.
        player.training=true
        s=open()
        player.training=false
    end
    for i=1,20 do
        if player.starts>0 then break end
        if not s.options[1] then
            s=open()
        else
            local reply=t.template:getScreen(s.options[1][2])
            s=t.handler:runScreenHandlers(t.template,player,t.npc,0,reply)
        end
    end
    local first=assert(squad.TIER4_QUEST_STRING_1)
    local journal="spacequest/"..first.type.."/"..first.name
    assert(player.starts==1 and player:isJournalQuestActive(journal),name.." missing "..journal)
    assert(player.datapad.name==first.name and player.datapad.kind==first.type)
    local again=open()
    assert(player.starts==1 and player.tier==4 and player:isJournalQuestActive(journal))
    local lock=({Corsec="on_mission",Havoc="has_mission"})[name] or "tier4_on_mission"
    assert(again.id==lock,name.." unexpected active dialogue "..again.id)
    print(name,again.id,first.name)
end
for _,row in ipairs(routes) do
    check(table.unpack(row))
end
