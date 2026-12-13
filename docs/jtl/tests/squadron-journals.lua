-- Exercise actual mission registration and ground acceptance for every upper-tier journal.
local pilot, _, reset, routes = assert(loadfile("docs/jtl/tests/tier-three-handoffs.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/"
local registered, seen, counts = {}, {}, {story=0, duty=0, side=0}
local create = giveItem
function giveItem(pad, path)
    local item = create(pad, path)
    pad.created = (pad.created or 0) + 1
    function item:isMissionObject() return true end
    function item:isSpaceDutyMission() return pad.duty end
    function item:getQuestCRC() return getHashCode("spacequest/" .. pad.kind .. "/" .. pad.name) end
    function item:setSpaceDutyMission() pad.duty = true end
    pad.entry = item
    return item
end
function registerScreenPlay(name)
    local q = assert(_G[name], name)
    if q.questType and q.questName then
        registered[q.questType .. "_" .. q.questName] = q
    end
end
function includeFile(path)
    if path:match("^space/SpaceDuty") or path:match("^space/squadrons/") then dofile(root .. path) end
end
dofile(root .. "space/screenplays.lua")
local function check(row, category)
    local name = row.type .. "_" .. row.name
    if seen[name] then return end
    seen[name] = true
    local q = assert(registered[name], "unregistered " .. name)
    assert(q.questType == row.type and q.questName == row.name and _G[q.className]==q, name)
    assert(q.questZone:match("^space_"), name .. ": invalid zone")
    if category ~= "side" then
        reset()
        pilot.planet, pilot.starts, pilot.observer = "tatooine", 0, nil
        -- Existing story missions must not block a player's first duty.
        local story = {isMissionObject=function() return true end,
                       isSpaceDutyMission=function() return false end}
        pilot.datapad, pilot.quests, pilot.waypoints = {
            getContainerObjectsSize=function() return 1 end,
            getContainerObject=function() return story end
        }, {}, {}
        q:startQuest(pilot, nil)
        assert(pilot:isJournalQuestActive("spacequest/" .. row.type .. "/" .. row.name), name)
        assert(pilot.starts == 1 and pilot.observer == q.className, name .. ": missing travel observer")
        assert((pilot.datapad.duty or false)==(category=="duty"), name .. ": duty flag")
        if category=="duty" then
            local entry = pilot.datapad.entry
            pilot.datapad.getContainerObject = function() return entry end
            -- A running duty must not be accepted twice.
            SpaceHelpers:activateSpaceQuest(pilot, nil, row.type, row.name, true)
            assert(pilot.datapad.created == 1 and pilot.starts == 1, name)
            -- Clearing the journal alone leaves the same item in the datapad.
            pilot.quests, pilot.starts, pilot.observer = {}, 0, nil
            q:startQuest(pilot, nil)
            assert(pilot.starts == 1 and pilot.observer == q.className, name .. ": failed to recover duty")
            assert(pilot.datapad.created == 1 and pilot.datapad.entry == entry, name .. ": duplicate duty")
            -- A different assignment already occupies the duty slot.
            pilot.quests, pilot.starts, pilot.observer = {}, 0, nil
            local occupied = {isMissionObject=function() return true end,
                              getQuestCRC=function() return "another duty" end,
                              isSpaceDutyMission=function() return true end}
            pilot.datapad = {getContainerObjectsSize=function() return 1 end,
                             getContainerObject=function() return occupied end}
            q:startQuest(pilot, nil)
            assert(pilot.starts==0 and not pilot.observer, name .. ": rejected duty registered a travel observer")
        end
    end
    counts[category] = counts[category]+1
end
local failures = {}
for _, route in ipairs(routes) do
    local squad = _G[route[1] .. "SquadronScreenplay"]
    for key,row in pairs(squad) do
        if key:match("^TIER[234]_QUEST_STRING_") and type(row)=="table" and row.type then
            local category = key:match("DUTY") and "duty" or key:match("SIDE") and "side" or "story"
            local ok,err = pcall(check,row,category)
            if not ok then failures[#failures+1]=route[1] .. " " .. key .. " " .. err end
        end
    end
end
table.sort(failures)
assert(#failures==0,table.concat(failures,"\n"))
assert(#routes==9 and counts.story>=114 and counts.duty>=66 and counts.side>=210)
print("JOURNALS",counts.story,counts.duty,counts.side)
