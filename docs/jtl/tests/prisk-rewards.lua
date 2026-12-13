-- Stage journals, then exercise Prisk's real screens, flags and payouts.
local p, trainer, reset = assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/"
for _,kind in ipairs({"Recovery","Assassinate","Inspect","Patrol","Survival"}) do
    dofile(root.."Space"..kind.."Screenplay.lua")
end
dofile(root.."squadrons/BlackEpsilonSquadronScreenplay.lua")
dofile(root.."squadrons/BlackEpsilonSquadronMissionScreenplay.lua")
local t = trainer("prisk_kith_vys", "imperial/black_epsilon_squadron/hakassha_sireen")
local flags = reset()
p.faction, p.squadron, p.tier, p.planet = FACTIONIMPERIAL, BLACK_EPSILON_SQUADRON, 2, "talus"
p.credits, p.quests, p.skills, p.inventory = 0, {}, {pilot_imperial_navy_novice=true}, {items={}}
function p:getExperience() return 0 end
function p:getFactionStanding() return 1000 end
function p:doAnimation() end
t.npc.doAnimation = p.doAnimation
flags["42BlackEpsilonSquadronScreenplay:sireen_finished"] = "1"
flags["42BlackEpsilonSquadronScreenplay:StartedSireenTier2"] = "1"
local function claim(s)
    t.handler:runScreenHandlers(t.template, p, t.npc, 0, s)
end
for i,word in ipairs({"first","second","third","fourth","fifth","sixth"}) do
    local quest = BlackEpsilonSquadronScreenplay["TIER2_QUEST_STRING_"..i]
    local key = "spacequest/"..quest.type.."/"..quest.name
    local paid = "42"..quest.name..":reward"
    local screen = "tier2_"..word.."_mission_success"
    local before = p.credits
    p.quests[key] = "active"
    claim(t.template:getScreen(screen))
    assert(not flags[paid] and p.credits == before, "early "..word)
    p.quests[key] = "complete"
    local s = t.handler:getInitialScreen(p, t.npc, t.template)
    assert(s.id == screen, word.." got "..s.id)
    claim(s)
    local amount = i == 6 and 0 or 5000
    assert(flags[paid] == "1" and p.credits == before + amount, "payout "..word)
    claim(s)
    assert(p.credits == before + amount, "repeated "..word)
end
