-- Run from the checkout root. Simulate the engine's per-owner vectors and timers.
SpaceQuestLogic = {new = function(_, t) return t end}
function registerScreenPlay() end
dofile("MMOCoreORB/bin/scripts/screenplays/space/SpaceRecoveryScreenplay.lua")
local q = SpaceRecoveryScreenplay
q.questName, q.questType, q.questZone = "probe", "recovery", "space_yavin4"
q.attackDelay, q.attackShips = 80, {{"missing", "a", "b", "missing"}, {"c", "missing"}}
q.recoveryPoints = {
	{patrolPointName="first", escortNumber=4},
	{patrolPointName="second", escortNumber=8},
	{patrolPointName="third", escortNumber=8}
}

local active, tasks, completions, nextID = true, 0, 0, 100
local arrived, failures, failureNotices = false, 0, 0
local objects, data, vectors, markers, timers, areas = {}, {}, {}, {}, {}, {}
local function noop() end
function SceneObject(value) return value end
CreatureObject, ShipAiAgent, ShipObject = SceneObject, SceneObject, SceneObject
function getSceneObject(id) return objects[id] end
function writeData(k, v) data[k] = v end
function readData(k) return data[k] or 0 end
function deleteData(k) data[k] = nil end
function readStringVectorSharedMemory(k) return {table.unpack(vectors[k] or {})} end
function writeStringVectorSharedMemory(k, ids)
	assert(not vectors[k], "replace the old vector before writing " .. k)
	vectors[k] = {}
	for _, id in ipairs(ids) do table.insert(vectors[k], tostring(id)) end
end
function deleteStringVectorSharedMemory(k) vectors[k] = nil end
function isZoneEnabled() return true end
function getRandomNumber() return 1 end
function LuaStringIdChatParameter() return {setTO=noop, setDI=noop, _getObject=noop} end
createObserver, dropObserver = noop, noop
local function key(obj, name) return obj.id .. ":" .. name end
local finishes = {}
function createEvent(ms, class, name, obj, arg)
	assert(not timers[key(obj, name)], "duplicate timer " .. name)
	timers[key(obj, name)] = ms
	if name == "finishRecovery" then
		assert(type(arg) == "string")
		table.insert(finishes, function() q:finishRecovery(obj, arg) end)
	end
end
function cancelEvent(class, name, obj)
	assert(class == q.className)
	timers[key(obj, name)] = nil
end
SpaceHelpers = {
	isSpaceQuestActive = function() return active end,
	isSpaceQuestComplete = function() return false end,
	isSpaceQuestTaskComplete = function(_, _, _, _, index) assert(index == 3) return arrived end,
	failSpaceQuest = function() active, failures = false, failures + 1 end,
	sendQuestUpdate = function(_, _, msg)
		if msg == "@space/quest:warpout_failure" then failureNotices = failureNotices + 1 end
	end,
	clearQuestWaypoint = noop, getPlayerSpaceFactionHash = function() return 1 end,
	completeSpaceQuestTask = function(_, _, _, _, index)
		assert(index == 3)
		arrived = true
		tasks = tasks + 1
	end,
	completeSpaceQuest = function() active, completions = false, completions + 1 end,
}

local function idOf(self) return self.id end
local function yes() return true end
local published, leaders = {}, {}
local player = {id=42, getObjectID=idOf, isPlayerCreature=yes, getPlayerObject=noop,
	getRootParent=function() return {isShipObject=yes} end, sendSystemMessage=noop, playEffect=noop,
	addSpaceMissionObject=function(_, id, notify)
		markers[id] = true
		if notify then table.insert(published, id) end
	end,
	removeSpaceMissionObject=function(_, id) markers[id] = nil end}
objects[player.id] = player
local function ship(id)
	local s = {id=id, owner=42, getObjectID=idOf, isShipAiAgent=yes, isShipDisabled=noop, isShipDestroyed=noop,
		getMissionOwnerID=function(self) return self.owner end,
		setMissionOwner=function(self, p) self.owner = p.id end,
		getPositionX=noop, getPositionZ=noop, getPositionY=noop,
		getSpawnPointInFrontOfShip=function() return {1, 2, 3} end,
		getSpawnPointBehindShip=function() return {1, 2, 3} end, setFixedPatrol=noop,
		setWaveAttack=noop, setDespawnOnNoPlayerInRange=noop,
		addSpaceFactionEnemy=noop, removeSpaceFactionAlly=noop,
		createSquadron=function(self) table.insert(leaders, self.id) end,
		assignToSquadron=noop, engageShipTarget=noop, tauntPlayer=noop,
		assignFixedPatrolPointsTable=function(_, route) assert(table.concat(route, ",") == "first,second,third") end,
		setHyperspacing=function(self, value) self.departed = value end, setPosition=noop}
	objects[id] = s
	return s
end
function spawnShipAgent(template)
	if template == "missing" then return nil end
	nextID = nextID + 1
	return ship(nextID)
end
function spawnSpaceActiveArea()
	local area = {id=500+#areas, getObjectID=idOf}
	table.insert(areas, area)
	return area
end

local owner = player.id .. q.className
local transport, escort = ship(77), ship(78)
local progress = "77:" .. q.className .. ":recoveryShipProgress:"
writeData(owner .. ":recoveryShip:", transport.id)
writeStringVectorSharedMemory(owner .. ":spawnedShips:", {78})
markers[78] = true
q:spawnActiveAreas()
local function enter(n, obj) assert(q:notifyEnteredQuestArea(areas[n], obj or transport) == 0) end
enter(1)
assert(tasks == 0, "no credit before the return route is assigned")
q:assignRecoveryPoints(transport)
enter(1, escort)
enter(2)
assert(readData(progress) == 3)
enter(1)
enter(1)
enter(3)
assert(readData(progress) == 2, "duplicate and out-of-order entries advanced the route")

local function wave()
	local name = key(transport, "spawnAttackWave")
	assert(timers[name] == 80000)
	timers[name] = nil
	q:spawnAttackWave(transport)
end
local function attackers() return table.concat(readStringVectorSharedMemory(owner .. ":attackShips:"), ",") end
q:spawnAttackWave(transport)
wave()
assert(attackers() == "101,102,103" and vectors[owner .. ":spawnedShips:"][1] == "78")
assert(table.concat(published, ",") == "77,102,103", "publish the captured transport and each partial wave")
assert(table.concat(leaders, ",") == "101,103", "use the first surviving ship as leader")
wave()
assert(nextID == 103 and not timers[key(transport, "spawnAttackWave")], "two waves should pause spawning")
q:notifyAttackShipDestroyed(objects[101])
q:notifyAttackShipDestroyed(objects[101])
assert(readData(owner .. ":activeWaveCount_1:") == 1 and readData(owner .. ":killCount:") == 1)
q:notifyAttackShipDestroyed(objects[102])
wave()
assert(attackers() == "103,104,105" and readData(owner .. ":activeWaveCount_1:") == 2)
assert(readData(owner .. ":activeWaveCount_2:") == 1, "slot reuse overwrote an older wave")
q:notifyAttackShipDestroyed(objects[103])
assert(attackers() == "104,105")
q.attackShips[2] = {"missing"}
wave()
assert(attackers() == "104,105" and readData(owner .. ":activeWaveCount_2:") == 0)

enter(2)
enter(3)
enter(3)
assert(tasks == 1 and timers[key(player, "finishRecovery")] == 1000)
-- Arrival committed first. Destruction a frame later cannot reverse it.
q:notifyRecoveryShipDestroyed(transport)
q:spawnAttackWave(transport)
assert(failureNotices == 0 and #finishes == 1 and nextID == 105)
objects[105] = nil
finishes[1]()
finishes[1]()
assert(completions == 1 and not next(markers) and not next(vectors))
assert(transport.departed and escort.departed and objects[104].departed)
assert(timers[key(transport, "delayedDestroyShipAgent")] == 2000)
assert(not timers[key(transport, "spawnAttackWave")] and not timers[key(player, "finishRecovery")])
for k in pairs(data) do assert(k:match("^50%d:"), "leaked mission state " .. k) end

-- A late notification must not touch an active retry, even with the same owner.
active, arrived = true, false
q:notifyRecoveryShipDestroyed(transport)
finishes[1]()
assert(active and #finishes == 1 and failureNotices == 0, "old ship affected a retry before spawn")
local retry = ship(88)
writeData(owner .. ":recoveryShip:", retry.id)
arrived = true
finishes[1]()
assert(active and completions == 1, "a stale win completed a later assignment")
arrived = false
q:startRecovery(transport)
q:continueRecovery(transport)
q:assignRecoveryPoints(transport)
q:spawnAttackWave(transport)
q:notifyRecoveryShipDestroyed(transport)
q:notifyAttackShipDestroyed(objects[104])
q:notifyEscortShipDestroyed(escort)
enter(1)
assert(nextID == 105 and not next(markers) and not next(vectors))
assert(readData(owner .. ":killCount:") == 0 and not timers[key(player, "failQuest")])

-- Manual abort reaches failQuest after journal removal. A missing ship still has progress.
q:assignRecoveryPoints(retry)
createEvent(1000, q.className, "finishRecovery", player, "88")
createEvent(1000, q.className, "completeQuest", player)
createEvent(10000, q.className, "spawnRecoveryShip", player)
active, objects[88] = false, nil
q:failQuest(player, "false")
assert(not timers[key(player, "completeQuest")] and not timers[key(player, "spawnRecoveryShip")])
assert(not timers[key(player, "finishRecovery")])
assert(not next(markers) and not next(vectors) and completions == 1)
for k in pairs(data) do assert(k:match("^50%d:"), "leaked retry state " .. k) end
-- A missing last escort must not hide the transport from the pilot.
active, published = true, {}
q.preRecoveryPoints, q.escortShips = q.recoveryPoints, {"missing"}
q.recoverShip, q.recoveryConversationMobile = "transport", ""
SpaceHelpers.getRandomPositionInSphere = function() return {x=1, y=2, z=3} end
PlayerObject, setQuestStatus = SceneObject, noop
player.getPlayerObject = function() return {addWaypoint=noop} end
player.getZoneName = function() return q.questZone end
player.playMusicMessage = noop
q:spawnRecoveryShip(player)
assert(#published == 1 and published[1] == 106 and markers[106])
q:spawnRecoveryShip(player)
assert(nextID == 106 and #published == 1, "duplicate arrival replaced the marked transport")
-- This time the destruction notice wins the race with the final zone.
player.getPlayerObject = noop
q.parentQuestType = ""
local last = objects[106]
q:assignRecoveryPoints(last)
enter(1, last)
enter(2, last)
q:notifyRecoveryShipDestroyed(last)
q:notifyRecoveryShipDestroyed(last)
enter(3, last)
assert(failureNotices == 1 and not arrived and timers[key(player, "finishRecovery")] == 2000)
finishes[2]()
assert(active and failures == 0)
finishes[3]()
assert(not active and failures == 1 and completions == 1)
-- A capture callback can observe a destroyed ship before its observer runs.
for _, method in ipairs({"startRecovery", "continueRecovery", "assignRecoveryPoints"}) do
	active = true
	local target = ship(281475002209816 + failures)
	target.isShipDestroyed = yes
	writeData(owner .. ":recoveryShip:", target.id)
	local before = failures
	q[method](q, target)
	q:notifyRecoveryShipDestroyed(target)
	assert(active and failureNotices == before + 1)
	finishes[#finishes]()
	assert(not active and failures == before + 1)
end
print("PASS recovery route, partial spawns, overlapping waves, timer cancellation, cleanup and retry isolation")
