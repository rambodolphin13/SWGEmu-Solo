-- Run from the checkout root with Lua 5.3. Prior missions and skills are staged.
local p,trainer,reset,routes=assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
local root="MMOCoreORB/bin/scripts/screenplays/space/squadrons/"
local retreat={getWorldPositionX=function() return 2200.5 end,getWorldPositionY=function() return -3900.5 end}
local cell={getParent=function() return retreat end}
function getSceneObject(id)
    if id==1418875 then return cell end
    if id==42 then return p end
end
local second={
    Storm={"oberhaur","tatooine","colzet","StartedOberhaurTier2"},
    BlackEpsilon={"prisk_kith_vys","talus","sireen","StartedSireenTier2"},
    Inquisition={"fa_zoll","naboo","sinkko","StartedFaZollTier2"},
    CrimsonPhoenix={"eker","yavin4","socuna"},
    Vortex={"vrovel","dantooine","v3fx"},
    Havoc={"viopa","lok","kreezo",nil,"viopa"},
    Corsec={"rikkh","corellia","rhea",nil,"rikkh"},
    Rsf={"kaydine","naboo","dinge","KaydineIntroduction","kaydine"},
    Smuggler={"shamdon_kree","tatooine","dravis",nil,"dravis"}
}
local function check(name,path,npc,planet)
    local faction,team=path:match("([^/]+)/([^/]+)/")
    local tree="pilot_"..(faction=="neutral" and faction or faction.."_navy")
    dofile(root..name.."SquadronScreenplay.lua")
    if name=="BlackEpsilon" then dofile(root.."BlackEpsilonSquadronMissionScreenplay.lua") end
    if name=="Storm" then dofile(root.."StormSquadronTier3Screenplay.lua") end
    local squad=_G[name.."SquadronScreenplay"]
    local row=second[name]
    local t=trainer(row[1],row[5] and faction.."/"..team.."/"..row[5] or path)
    t.npc.doAnimation=p.doAnimation
    local flags=reset()
    local prefix="42"..name.."SquadronScreenplay:"
    flags[prefix..row[3].."_finished"]="1"
    if row[4] then flags[prefix..row[4]]="1" end
    if name=="Smuggler" then
        flags[prefix.."talon_finished"]="1"
        flags[prefix.."shamdon_started"]="1"
    end
    p.faction=faction=="imperial" and FACTIONIMPERIAL or faction=="rebel" and FACTIONREBEL or 0
    p.squadron=assert(_G[team:upper()])
    p.tier,p.planet,p.starts,p.credits,p.training=2,row[2],0,0,false
    p.waypoints,p.quests,p.skills,p.inventory,p.datapad={},{},{[tree.."_novice"]=true},{items={}},{}
    for rank=1,2 do
        for _,branch in ipairs({"starships","weapons","procedures","droid"}) do
            p.skills[tree.."_"..branch.."_0"..rank]=true
        end
    end
    local function open()
        local s=t.handler:getInitialScreen(p,t.npc,t.template)
        return t.handler:runScreenHandlers(t.template,p,t.npc,0,s)
    end
    local final=squad["TIER2_QUEST_STRING_"..(({Storm=3,BlackEpsilon=6})[name] or 4)]
    local terminal="spacequest/"..final.type.."/"..final.name
    if name=="Smuggler" then
        for _,id in ipairs({"assassinate/tatooine_privateer_tier2_3a","escort/tatooine_privateer_tier2_4a"}) do
            p.quests["spacequest/"..id]="complete"
            flags["42"..id:match("/(.+)")..":reward"]="1"
        end
    end
    local lesson=({Storm="tier2_train_droid",Inquisition="tier2_train_droid",
        Vortex="tier2_train_droid",CrimsonPhoenix="tier2_train_droid",
        Havoc="train_player_droid",Corsec="mission4_train_algorithms"})[name]
    if lesson then
        p.skills[tree.."_droid_02"]=nil
        p.training=true
        t.handler:runScreenHandlers(t.template,p,t.npc,0,t.template:getScreen(lesson))
        p.training=false
        assert(p.skills[tree.."_droid_02"],name.." missing skill")
        assert(p.tier==2,name.." last lesson skipped final assignment")
    end
    p.quests[terminal]="active"
    assert(open() and p.tier==2,"active journal promoted")
    p.quests[terminal]="complete"
    local paidKey="42"..final.name..":reward"
    local claim=open()
    if flags[paidKey]~="1" then
        local reply=t.template:getScreen(assert(claim.options[1],name.." missing reward reply")[2])
        claim=t.handler:runScreenHandlers(t.template,p,t.npc,0,reply)
    end
    local paid=({Storm=5000,CrimsonPhoenix=5000,Rsf=5000,Smuggler=5000})[name] or 0
    assert(flags[paidKey]=="1" and p.credits==paid,name.." missing final receipt")
    t.handler:runScreenHandlers(t.template,p,t.npc,0,claim)
    assert(p.credits==paid,name.." duplicate reward")
    if name=="Smuggler" then
        assert(p.tier==3)
    else
        p.skills[tree.."_droid_02"]=nil
        local before=open()
        assert(p.tier==2,"early promotion "..before.id)
        if lesson then
            -- A lesson after the receipt can promote immediately, even after
            -- Storm removes the completed mission from the journal.
            p.training=true
            t.handler:runScreenHandlers(t.template,p,t.npc,0,t.template:getScreen(lesson))
            p.training=false
            assert(p.tier==3,name.." paid final training failed")
        else
            p.skills[tree.."_droid_02"]=true
        end
        local promotion=open()
        assert(p.tier==3 and p.starts==0 and p.credits==paid,name.." promotion "..promotion.id)
    end
    local wp=({Havoc={-6925,-5707},Corsec={475,4779},Inquisition={2200,-3901}})[name]
    if wp then
        open()
        assert(#p.waypoints==1,name.." missing or duplicate waypoint")
        p.waypoints={}
        open()
        assert(#p.waypoints==1 and p:getWaypointAt(wp[1],wp[2],planet),name.." missing replacement")
    end
    t=trainer(npc,path)
    if wp then assert(p.waypoints[1].name==t.npc.objectName,name.." wrong waypoint") end
    t.npc.doAnimation=p.doAnimation
    p.planet=planet
    local s=open()
    for i=1,32 do
        if p.starts>0 then break end
        if not s.options[1] then s=open()
        else
            local reply=t.template:getScreen(s.options[1][2])
            s=t.handler:runScreenHandlers(t.template,p,t.npc,0,reply)
        end
    end
    local first=assert(squad.TIER3_QUEST_STRING_1)
    local journal="spacequest/"..first.type.."/"..first.name
    assert(p.starts==1 and p:isJournalQuestActive(journal),name.." missing "..journal)
    assert(p.datapad.name==first.name and p.datapad.kind==first.type)
    local again=open()
    assert(p.starts==1 and p.tier==3 and p:isJournalQuestActive(journal))
    local lock=({CrimsonPhoenix="tier3_has_mission",Vortex="tier3_has_mission",Havoc="has_mission",
                 Corsec="on_mission",Rsf="on_mission"})[name] or "tier3_on_mission"
    assert(again.id==lock and p.credits==paid,name.." repeated offer or reward "..again.id)
end
for _,row in ipairs(routes) do
    check(table.unpack(row))
end
