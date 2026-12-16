-- SWG-060. Exercise actual Kessel report handlers and surrender logic with staged journals.
local p, trainer, reset, routes = assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/"
function includeFile(path)
    if path:match("^space/SpaceDuty") or path:match("^space/squadrons/") then
        dofile("MMOCoreORB/bin/scripts/screenplays/"..path)
    end
end
dofile(root.."screenplays.lua")
local declann = trainer("nial_declann","imperial/nial_declann")
local burke = trainer("willham_burke","rebel/willham_burke")
function p:setPilotTier(tier) self.tier = tier end
function p:resetPilotTier() self.tier = 0 end
function p:surrenderSkill(key) self.skills[key] = nil end
function p:isNeutralPilot() return self.skills.pilot_neutral_novice end
function p:isImperialPilot() return self.skills.pilot_imperial_navy_novice end
function p:isRebelPilot() return self.skills.pilot_rebel_navy_novice end
local function check(row, master)
    local name = row[1]
    local squad = _G[name.."SquadronScreenplay"]
    local faction, team = row[2]:match("([^/]+)/([^/]+)/")
    local profession = faction=="neutral" and faction or faction.."_navy"
    local side = master==declann and "imperial" or "rebel"
    local report = master==declann and "Declann" or "Burke"
    local flags = reset()
    p.tier, p.squadron, p.credits, p.starts = 5, _G[team:upper()], 0, 0
    p.quests, p.skills, p.badges, p.inventory, p.datapad, p.waypoints = {}, {}, {}, {items={}}, {}, {}
    for _, skill in ipairs(SpaceHelpers.pilotSkills[faction.."Pilot"]) do
        if not skill:match("_master$") then p.skills[skill]=true end
    end
    local first = "spacequest/destroy/master_"..side.."_1"
    local second = "spacequest/destroy/master_"..side.."_2"
    local referral = "42"..name.."SquadronScreenplay:reportTo"..report
    local receipts = {}
    for key, q in pairs(squad) do
        if key:match("^QUEST_STRING_%d+$") or key:match("^TIER%d_QUEST_STRING_%d+$") then
            local receipt = "42"..q.name..":reward"
            flags[receipt] = "1"
            receipts[receipt] = true
        end
    end
    local unrelated = "spacequest/destroy/master_"..(side=="rebel" and "imperial" or "rebel").."_1"
    p.quests[unrelated] = "complete"
    if faction=="neutral" then flags[referral]="1" end
    p.quests[first], p.quests[second] = "complete", "complete"
    local function open()
        return master.handler:getInitialScreen(p,master.npc,master.template).id
    end
    local function claim()
        master.handler:runScreenHandlers(master.template,p,master.npc,0,
            master.template:getScreen("claim_master_rewards"))
    end
    assert(open()=="final_report")
    claim()
    assert(open()=="completed" and p.skills["pilot_"..profession.."_master"])
    claim()
    assert(#p.badges==1 and p.credits==25000 and #p.inventory.items==1)
    local badge = p.badges[1]
    SpaceHelpers:surrenderPilot(p)
    assert(p.tier==0 and not next(p.skills), "skills not cleared")
    assert(not p.quests[first] and not p.quests[second], "Kessel journal survived surrender")
    assert(p.quests[unrelated]=="complete", "unrelated journal changed")
    for receipt in pairs(receipts) do
        assert(not flags[receipt], receipt.." survived surrender")
    end
    assert(not flags[referral], "referral survived surrender")
    assert(#p.badges==1 and p.badges[1]==badge)
    -- Simulate a player with a stale save joining another squadron on this side.
    p.squadron = master==declann and (name=="Storm" and INQUISITION_SQUADRON or STORM_SQUADRON)
        or (name=="Havoc" and VORTEX_SQUADRON or HAVOC_SQUADRON)
    p.skills["pilot_"..side.."_navy_novice"] = true
    p.tier = 1
    p.quests[first] = "complete"
    assert(open()=="not_eligible")
    master.handler:runScreenHandlers(master.template,p,master.npc,0,
        master.template:getScreen("accept_second_master_mission"))
    assert(not p.quests[second] and p.starts==0)
    p.quests[second] = "complete"
    assert(open()=="not_eligible", "novice offered a stale Kessel report")
    claim()
    assert(#p.badges==1 and p.badges[1]==badge and p.credits==25000 and #p.inventory.items==1)
    assert(not p.skills["pilot_"..side.."_navy_master"])
    -- The old badge must not prevent a new career after legitimate progression.
    p.quests[first], p.quests[second], p.tier = nil, nil, 5
    assert(open()=="briefing")
    p.quests[first], p.quests[second] = "complete", "complete"
    assert(open()=="final_report")
    claim()
    claim()
    assert(#p.badges==2 and p.badges[1]==badge and p.badges[2]~=badge)
    assert(open()=="completed" and p.credits==50000 and #p.inventory.items==2)
end
local errors, runs = {}, 0
for _,row in ipairs(routes) do
    local master = (row[2]:match("^imperial/") or row[1]=="Rsf") and declann or burke
    for _,t in ipairs({master,row[1]=="Corsec" and declann or nil}) do
        local ok, err = pcall(check,row,t)
        runs = runs+1
        if not ok then errors[#errors+1]=row[1].." "..t.template.luaClassHandler..": "..err end
    end
end
assert(#errors==0,table.concat(errors,"\n"))
assert(runs==10)
print("PASS",runs,"Ace reports, repeat claims, surrender, badge retention and novice re-enlistment")
