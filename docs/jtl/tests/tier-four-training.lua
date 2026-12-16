-- SWG-059. Real trainer menus with staged journal outcomes and skill prerequisites.
-- These two squadrons can train all four boxes before the last mission.
local p, trainer, reset = assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/squadrons/"
local declann = trainer("nial_declann", "imperial/nial_declann")
function p:getExperience(kind)
    assert(kind == "space_combat_general")
    return self.xp
end
local function journal(q)
    return "spacequest/" .. q.type .. "/" .. q.name
end
local branches = {"starships", "weapons", "procedures", "droid"}
local function check(name, outcome, last)
    local corsec = name == "Corsec"
    local tree = corsec and "pilot_neutral" or "pilot_imperial_navy"
    local t = corsec and trainer("adwan_turoldine", "neutral/corsec_squadron/turoldine")
        or trainer("jace_yiaso", "imperial/inquisition_squadron/barn_sinkko")
    dofile(root .. name .. "SquadronScreenplay.lua")
    local squad = _G[name .. "SquadronScreenplay"]
    local flags = reset()
    p.faction, p.squadron = corsec and 0 or FACTIONIMPERIAL, corsec and CORSEC_SQUADRON or INQUISITION_SQUADRON
    p.tier, p.planet, p.starts, p.credits = 4, corsec and "dantooine" or "naboo", 0, 0
    p.waypoints, p.quests, p.skills, p.inventory, p.datapad = {}, {}, {[tree.."_novice"]=true}, {items={}}, {}
    flags["42"..name.."SquadronScreenplay:"..(corsec and "StartedTuroldine" or "StartedSinkkoTier4")] = "1"
    for i=1,3 do
        flags["42"..squad["TIER4_QUEST_STRING_"..i].name..":reward"] = "1"
    end
    p.quests[journal(squad["TIER4_QUEST_STRING_3_SIDE"..outcome])] = "complete"
    for _, branch in ipairs(branches) do
        for rank=1,(last == branch and 3 or 4) do
            p.skills[tree.."_"..branch.."_0"..rank] = true
        end
    end
    local function open()
        local s = t.handler:getInitialScreen(p,t.npc,t.template)
        return t.handler:runScreenHandlers(t.template,p,t.npc,0,s)
    end
    local training = corsec and "ready_train_pilot" or "ready_train_tier4"
    p.xp = 999999
    assert(open().id ~= training, "lesson offered below the XP threshold")
    p.xp = 1000000
    local menu = open()
    assert(menu.id == training and #menu.options == 1, menu.id)
    local lesson = t.template:getScreen(menu.options[1][2])
    t.handler:runScreenHandlers(t.template,p,t.npc,0,lesson)
    assert(p.skills[tree.."_"..last.."_04"], "missing "..last)
    assert(p.tier == 4, "fourth lesson skipped the final assignment")
    assert(declann.handler:getInitialScreen(p,declann.npc,declann.template).id == "not_eligible")
    p.xp = 0
    local prefix = corsec and "" or "tier4_"
    local s = open()
    assert(s.id == prefix.."fourth_mission", s.id)
    for i=1,20 do
        if p.starts > 0 then break end
        local reply = t.template:getScreen(assert(s.options[1],s.id)[2])
        s = t.handler:runScreenHandlers(t.template,p,t.npc,0,reply)
    end
    local final = squad.TIER4_QUEST_STRING_4
    local key = "42"..final.name..":reward"
    assert(p.starts == 1 and p:isJournalQuestActive(journal(final)))
    assert(open().id == prefix.."on_mission" and p.tier == 4 and not flags[key])
    p.quests[journal(final)] = "complete"
    local terminal = squad["TIER4_QUEST_STRING_4_SIDE"..(corsec and 3 or 4)]
    p.quests[journal(terminal)] = "active"
    assert(open().id == prefix.."on_mission" and p.tier == 4 and not flags[key])
    p.quests[journal(terminal)] = "complete"
    local report = open()
    assert(flags[key] == "1", "missing final receipt")
    assert(p.tier == 5 and open().id == "master_mission", report.id)
    assert(open().id == "master_mission" and p.tier == 5 and p.starts == 1)
    if corsec then
        local duty = squad.TIER4_QUEST_STRING_DUTY_4
        p.quests[journal(duty)] = "active"
        assert(open().id == "on_mission", "active destroy duty treated as complete")
    else
        assert(declann.handler:getInitialScreen(p,declann.npc,declann.template).id == "briefing")
    end
end
local errors, runs = {}, 0
for _, route in ipairs({{"Corsec","2A"},{"Corsec","2B"},{"Inquisition","2"}}) do
    for _, last in ipairs(branches) do
        local ok, err = pcall(check, route[1], route[2], last)
        runs = runs + 1
        if not ok then errors[#errors+1] = table.concat(route," ").." "..last..": "..err end
    end
end
assert(#errors == 0,table.concat(errors,"\n"))
print("PASS", runs, "Tier 4 lesson, assignment, report and referral paths")
