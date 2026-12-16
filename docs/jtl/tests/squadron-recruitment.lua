-- Exercise trainer templates directly. Journal outcomes, XP, storage and ship grants are simulated.
local p, trainer, reset, routes = assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/squadrons/"
local recruits = {
    Storm={"akal_colzet","tatooine"}, BlackEpsilon={"hakassha_sireen","talus"},
    Inquisition={"barn_sinkko","naboo"}, CrimsonPhoenix={"da_la_socuna","tatooine"},
    Havoc={"kreezo","corellia"}, Vortex={"v3_fx","naboo"}, Corsec={"rhea","corellia"},
    Rsf={"dinge","naboo"}, Smuggler={"dravis","tatooine"}
}
function p:isNeutralPilot() return self.skills.pilot_neutral_novice end
function p:isRebelPilot() return self.skills.pilot_rebel_navy_novice end
function p:isImperialPilot() return self.skills.pilot_imperial_navy_novice end
function p:setSquadronType(squadron) self.squadron = squadron end
function p:setFaction(faction) self.faction = faction end
function p:setFactionStatus(status) self.status = status end
function p:hasCertifiedShip() return self.ship end
function p:getExperience(kind)
    assert(kind=="space_combat_general")
    return 7500 -- Black Epsilon needs a paid lesson after its first assignment.
end
function grantStarterShip(pilot, faction)
    assert(not pilot.ship, "duplicate starter grant")
    pilot.ship = faction
end

local links, errors, runs = 0, {}, 0
local function checkLinks(t)
    for id, screen in pairs(t.template.screens) do
        for _,option in ipairs(screen.options or {}) do
            if not t.template.screens[option[2]] then
                errors[#errors+1] = t.template.luaClassHandler.." "..id.." -> "..option[2]
            end
            links = links+1
        end
    end
end
local function recruit(t, name, faction, team, existing, defer)
    local flags = reset()
    p.skills, p.quests, p.waypoints, p.inventory, p.datapad = {}, {}, {}, {items={}}, {}
    p.planet, p.tier, p.squadron, p.faction = recruits[name][2], 0, 0, 0
    p.credits, p.starts, p.ship = 0, 0, existing and "owned" or nil
    local function open()
        local s = t.handler:getInitialScreen(p,t.npc,t.template)
        return t.handler:runScreenHandlers(t.template,p,t.npc,0,s)
    end
    local s = open()
    for step=1,10 do
        if p.starts > 0 then break end
        local index = defer and (s.id=="thank_you" or s.id=="yes_ship") and 2 or 1
        local nextId = assert(s.options[index], s.id)[2]
        s = t.handler:runScreenHandlers(t.template,p,t.npc,index-1,t.template:getScreen(nextId))
        if index == 2 then
            assert(s.id=="i_need_to" and s.stopConversation=="true" and p.starts==0)
            s = open()
            defer = false
        end
    end
    local tree = faction == "neutral" and faction or faction.."_navy"
    local squad = _G[name.."SquadronScreenplay"]
    local first, side, second = squad.QUEST_STRING_1, squad.QUEST_STRING_1_SIDE, squad.QUEST_STRING_2
    assert(not defer and p:hasSkill("pilot_"..tree.."_novice") and p.tier == 1)
    assert(p.squadron == _G[team:upper()] and p.ship == (existing and "owned" or faction))
    assert(p.starts == 1 and p:isJournalQuestActive("spacequest/"..first.type.."/"..first.name))
    open()
    assert(p.starts == 1 and p.credits == 0)
    -- Stage the patrol and ambush results, then use the real trainer to claim the payout.
    p.quests["spacequest/"..first.type.."/"..first.name] = "complete"
    p.quests["spacequest/"..side.type.."/"..side.name] = "complete"
    local key = "spacequest/"..second.type.."/"..second.name
    s = open()
    for i=1,10 do
        if p:isJournalQuestActive(key) then break end
        if not s.options[1] then
            s = open()
        else
            s = t.handler:runScreenHandlers(t.template,p,t.npc,0,t.template:getScreen(s.options[1][2]))
        end
    end
    assert(p.starts==2 and p:isJournalQuestActive(key), s.id)
    assert(flags["42"..first.name..":reward"]=="1" and p.credits==100, p.credits)
    open()
    assert(p.starts==2 and p.credits==100)
    p.quests[key]="complete"
    open()
    open()
    assert(flags["42"..second.name..":reward"]=="1" and p.credits==300, p.credits)
    runs = runs + 1
end
for _,row in ipairs(routes) do
    local name, path = row[1], row[2]
    local faction, team = path:match("([^/]+)/([^/]+)/")
    local npc = recruits[name][1]
    local t = trainer(npc,faction.."/"..team.."/"..npc)
    t.npc.doAnimation = p.doAnimation
    dofile(root..name.."SquadronScreenplay.lua")
    if name == "BlackEpsilon" then dofile(root.."BlackEpsilonSquadronMissionScreenplay.lua") end
    checkLinks(t)
    for _,existing in ipairs({false,true}) do
        for n=1,name=="Corsec" and 2 or 1 do
            local ok, err = pcall(recruit,t,name,faction,team,existing,n==2)
            if not ok then errors[#errors+1] = name.." "..tostring(existing).." "..err end
        end
    end
end
-- Other trainers sharing their recruiter's conversation are covered above.
for _,row in ipairs({
    {"rikkh","neutral/corsec_squadron/rikkh"}, {"ramna","neutral/corsec_squadron/ramna"},
    {"adwan_turoldine","neutral/corsec_squadron/turoldine"},
    {"kaydine","neutral/rsf_squadron/kaydine"}, {"dulios","neutral/rsf_squadron/dulios"},
    {"talon_karrde","neutral/smuggler_squadron/talon_karrde_pilot"},
    {"viopa","rebel/havoc_squadron/viopa"}, {"aqzow","rebel/havoc_squadron/aqzow"},
    {"warvog_arkon","rebel/havoc_squadron/arkon"},
    {"vrak","rebel/havoc_squadron/vrak"},
    {"beissa","neutral/smuggler_squadron/beissa"},
    {"barlow","imperial/inquisition_squadron/barlow_inquisition"},
    {"alozen","imperial/storm_squadron/alozen"},
    {"kilnstrider","imperial/storm_squadron/kilnstrider"},
    {"nial_declann","imperial/nial_declann"}, {"willham_burke","rebel/willham_burke"}
}) do
    checkLinks(trainer(table.unpack(row)))
end
assert(#errors == 0,table.concat(errors,"\n"))
assert(runs==20)
print("PASS", runs, "signup and first two payouts,", links, "static trainer links")
