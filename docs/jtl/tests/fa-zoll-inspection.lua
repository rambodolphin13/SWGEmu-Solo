-- Stage only the journal state. Run the actual Fa Zoll dialogue and reward.
local p, trainer, reset = assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/"
dofile(root.."SpaceInspectScreenplay.lua")
dofile(root.."squadrons/InquisitionSquadronScreenplay.lua")
local t = trainer("fa_zoll", "imperial/inquisition_squadron/barn_sinkko")
local flags = reset()
p.faction, p.squadron, p.tier, p.planet = FACTIONIMPERIAL, INQUISITION_SQUADRON, 2, "naboo"
p.credits, p.quests, p.skills, p.inventory = 0, {}, {pilot_imperial_navy_novice=true}, {items={}}
function p:getExperience() return 0 end
function p:getFactionStanding() return 1000 end
function p:doAnimation() end
t.npc.doAnimation = p.doAnimation
flags["42InquisitionSquadronScreenplay:sinkko_finished"] = "1"
flags["42InquisitionSquadronScreenplay:StartedFaZollTier2"] = "1"
flags["42SpaceLandingPermission:emperors_retreat"] = "1"
local function open()
    return t.handler:getInitialScreen(p, t.npc, t.template)
end
local key = "spacequest/inspect/naboo_imperial_tier2_1"
assert(not inspect_naboo_imperial_tier2_1.sideQuest)
p.quests[key] = "active"
assert(open().id ~= "tier2_first_mission_success")
p.quests[key] = "complete"
local s = open()
assert(s.id == "tier2_first_mission_success", s.id)
t.handler:runScreenHandlers(t.template, p, t.npc, 0, s)
assert(p.credits == 5000)
assert(open().id == "tier2_second_mission", open().id)
t.handler:runScreenHandlers(t.template, p, t.npc, 0, s)
assert(p.credits == 5000)
