-- Run from the checkout root. Exercise the real inspection observers.
SpaceQuestLogic = { new = function(_, t) return t end }
function registerScreenPlay() end
dofile("MMOCoreORB/bin/scripts/screenplays/space/SpaceInspectScreenplay.lua")
local q = SpaceInspectScreenplay
q.questZone, q.questName, q.questType = "space_lok", "probe", "inspect"
q.inspectTargets, q.inspectCargo = {"shuttle"}, "cargo"
local data, active, completions = {}, true, 0
function readData(k) return data[k] or 0 end
function writeData(k,v) data[k] = v end
function deleteData(k) data[k] = nil end
function getHashCode(s) return assert(({cargo=12, ["spacequest/inspect/probe"]=34})[s]) end
function SceneObject(id)
	return {
		getObjectID = function() return id end,
		getZoneName = function() return id == 5 and "space_yavin4" or "space_lok" end
	}
end
function ShipAiAgent(id)
	return {getShipAgentTemplateName = function() return id == 6 and "other" or "shuttle" end}
end
function getSceneObject(id) assert(id == 0, "ambient ship sent for despawn") end
function readStringVectorSharedMemory() return {} end
function deleteStringVectorSharedMemory() end
function hasObserver() return false end
function createObserver() end
function createEvent(_, _, method) assert(method == "completeQuest") completions = completions + 1 end
SpaceHelpers = {
	isSpaceQuestActive = function() return active end,
	completeSpaceQuestTask = function() end,
	activateSpaceQuestTask = function() end,
	sendQuestUpdate = function() end
}
local key = "1:inspectDock:3"
assert(q:inspectedShip(1, 3, 13) == 0)
assert(q:inspectedShip(1, 5, 12) == 0)
assert(q:inspectedShip(1, 6, 12) == 0)
assert(next(data) == nil)
assert(q:inspectedShip(1, 3, 12) == 1 and data[key] == 34)
assert(q:dockedShip(2, 3, 12) == 0)
assert(q:dockedShip(1, 4, 12) == 0)
assert(q:dockedShip(1, 3, 13) == 0)
active = false
assert(q:dockedShip(1, 3, 12) == 0 and completions == 0)
q:cleanUpQuestData(1)
assert(next(data) == nil and q:inspectedShip(1, 3, 12) == 0)
active = true
q.spawnInspectTarget = true
writeData("1:SpaceInspectScreenplay:inspectTargetID", 3)
assert(q:inspectedShip(1, 4, 12) == 0)
assert(q:inspectedShip(1, 3, 12) == 1)
assert(q:dockedShip(1, 3, 12) == 1 and data[key] == nil)
assert(q:dockedShip(1, 3, 12) == 0 and completions == 1)

-- The Vortex trap must match the pilot's active assignment just like a cargo scan.
q.inspectOnly = true
active = false
assert(q:inspectedShip(1, 3, 12) == 0)
active = true
assert(q:inspectedShip(2, 3, 12) == 0)
assert(q:inspectedShip(1, 4, 12) == 0)
assert(q:inspectedShip(1, 3, 13) == 0 and completions == 1)
assert(q:inspectedShip(1, 3, 12) == 1 and completions == 2)
assert(data[key] == nil and q:dockedShip(1, 3, 12) == 0)
