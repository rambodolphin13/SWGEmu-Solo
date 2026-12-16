SpaceRecoveryScreenplay = SpaceQuestLogic:new {
	className = "SpaceRecoveryScreenplay",

	-- Screenplay Specific Variables

	DEBUG_SPACE_RECOVERY = false,

	arrivalDelay = 5, -- In Seconds

	recoverShip = "",
	recoveryConversationMobile = "",

	preRecoveryPoints = {
		--{patrolPointName = "", x = -4381, z = -4943, y = -7262, patrolNumber = 1, radius = 150},
	},

	recoveryPoints = {
		--{patrolPointName = "", x = -4381, z = -4943, y = -7262, patrolNumber = 1, radius = 150},
	},

	escortSpeed = 20,
	testEscortSpeed = 40,

	attackDelay = 30, -- In Seconds

	attackShips = {
		{},
	},

	recoveryDelay = 5,

	tauntData = {
		panicCount = 5,
		thanksCount = 5,
	},
}

registerScreenPlay("SpaceRecoveryScreenplay", false)

--[[

		Space Recovery Quest Functions

--]]

-- The first terminal event commits the outcome. The journal notification is
-- delayed briefly for the departure or destruction effect.
local function recoverySettled(quest, pPlayer, ownerID)
	return readData(ownerID .. quest.className .. ":failedType:") == 1
		or SpaceHelpers:isSpaceQuestTaskComplete(pPlayer, quest.questType, quest.questName, 3)
end

-- Delayed ship callbacks can outlive an abort and run during a new attempt.
local function currentRecoveryOwner(quest, pShip)
	if (pShip == nil or not SceneObject(pShip):isShipAiAgent()) then
		return nil
	end

	local ownerID = ShipAiAgent(pShip):getMissionOwnerID()
	local expected = readData(ownerID .. quest.className .. ":recoveryShip:")
	if (expected == 0 or expected ~= SceneObject(pShip):getObjectID()) then
		return nil
	end

	local pPlayer = getSceneObject(ownerID)
	if (pPlayer == nil or not SceneObject(pPlayer):isPlayerCreature()
			or not SpaceHelpers:isSpaceQuestActive(pPlayer, quest.questType, quest.questName)
			or recoverySettled(quest, pPlayer, ownerID)) then
		return nil
	end
	return pPlayer, ownerID
end

-- Bind both outcomes to this specific transport, even when the ship has
-- already left the scene. A duty completion can pay and start a new attempt.
function SpaceRecoveryScreenplay:finishRecovery(pPlayer, transportID)
	if (pPlayer == nil or not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)) then
		return
	end

	local key = SceneObject(pPlayer):getObjectID() .. self.className
	local expected = readData(key .. ":recoveryShip:")
	if (expected == 0 or expected ~= tonumber(transportID)) then
		return
	end
	if (readData(key .. ":failedType:") == 1) then
		self:failQuest(pPlayer, self.failureSplitOnObjectiveOnly and "objective" or "true")
	elseif (SpaceHelpers:isSpaceQuestTaskComplete(pPlayer, self.questType, self.questName, 3)) then
		self:completeQuest(pPlayer, "true")
	end
end

function SpaceRecoveryScreenplay:start()
	self:spawnActiveAreas()
end

function SpaceRecoveryScreenplay:startQuest(pPlayer, pNpc)
	if (pPlayer == nil) then
		Logger:log("Quest: " .. self.questName .. " Type: " .. self.questType .. " -- Failed to startQuest due to pPlayer being nil.", LT_ERROR)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":startQuest called -- QuestType: " .. self.questType .. " Quest Name: " .. self.questName)
	end

	if (pNpc == "") then
		pNpc = nil
	end

	-- Activate the Journal Quest
	SpaceHelpers:activateSpaceQuest(pPlayer, pNpc, self.questType, self.questName, false)
	-- The datapad can reject a second duty. Only track an active journal.
	if (not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)) then
		return
	end

	local spaceQuestHash = getHashCode(self.questZone)
	local zoneName = SceneObject(pPlayer):getZoneName()
	local playerZoneHash = getHashCode(zoneName)

	-- Check if the player is in the proper zone already
	if (playerZoneHash == spaceQuestHash and not SpaceHelpers:isInYacht(pPlayer)) then
		-- Complete the quest task 0
		SpaceHelpers:completeSpaceQuestTask(pPlayer, self.questType, self.questName, 0, false)

		-- Activate quest task 1
		SpaceHelpers:activateSpaceQuestTask(pPlayer, self.questType, self.questName, 1, true)

		createEvent(self.arrivalDelay * 1000, self.className, "setupRecover", pPlayer, "")
	end

	-- Create inital observer for player entering Zone and to handle failing quest
	if (not hasObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer)) then
		createObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer, 1)
	end
end

function SpaceRecoveryScreenplay:completeQuest(pPlayer, notifyClient)
	if (pPlayer == nil) then
		Logger:log("Quest: " .. self.questName .. " Type: " .. self.questType .. " -- Failed to completeQuest due to pPlayer being nil.", LT_ERROR)
		return
	end
	if (not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)) then
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":completeQuest called -- QuestType: " .. self.questType .. " Quest Name: " .. self.questName)
	end

	local notifyBool = true

	if (notifyClient == "false") then
		notifyBool = false
	end

	-- Complete the Journal Quest
	SpaceHelpers:completeSpaceQuest(pPlayer, self.questType, self.questName, notifyBool)

	-- Remove quest waypoint
	SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)

	-- Remove the zone entry observer
	dropObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer)

	self:despawnShips(pPlayer)

	self:cleanUpQuestData(SceneObject(pPlayer):getObjectID())

	if (self.sideQuest and (self.sideQuestSplitType == self.SIDE_QUEST_SPLIT_TYPES.COMPLETION or self.sideQuestSplitType == self.SIDE_QUEST_SPLIT_TYPES.BIDIRECTIONAL)) then
		local alertMessage = "@spacequest/" .. self.questType .. "/" .. self.questName .. ":split_quest_alert"

		-- Split Quest Alert
		createEvent(self.sideQuestDelay * 1000, "SpaceHelpers", "sendQuestAlert", pPlayer, alertMessage)

		-- Trigger Sidequest
		createEvent(self.sideQuestDelay * 1050, self.sideQuestType .. "_" .. self.sideQuestName, "startQuest", pPlayer, "")
	end
end

function SpaceRecoveryScreenplay:failQuest(pPlayer, notifyClient)
	if (pPlayer == nil) then
		Logger:log(self.questName .. " Type: " .. self.questType .. " -- Failed to failQuest due to pPlayer being nil.", LT_ERROR)
		return
	end

	if (not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName) and (notifyClient ~= "false" or not SpaceHelpers:isSpaceQuestComplete(pPlayer, self.questType, self.questName))) then
		-- A manual abort clears the journal before calling failQuest("false").
		-- Remove its timers and ships without starting an objective-loss branch.
		if (notifyClient == "false") then
			self:despawnShips(pPlayer)
			SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)
			dropObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer)
			self:cleanUpQuestData(SceneObject(pPlayer):getObjectID())
		end
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":failQuest called -- QuestType: " .. self.questType .. " Quest Name: " .. self.questName)
	end

	local notifyBool = true

	if (notifyClient == "false") then
		notifyBool = false
	end

	-- Despawn Any ships
	self:despawnShips(pPlayer)

	-- Set Quest failed
	SpaceHelpers:failSpaceQuest(pPlayer, self.questType, self.questName, notifyBool)

	-- Remove any patrol points
	SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)

	-- Remove the zone entry observer
	dropObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer)

	local playerID = SceneObject(pPlayer):getObjectID()

	local failedType = readData(playerID .. self.className .. ":failedType:")
	deleteData(playerID .. self.className .. ":failedType:")

	if (notifyBool) then
		local failedTypeString = ":failed_escape"

		if (failedType == 1) then
			failedTypeString = ":failed_destroy"
		end

		-- Quest Update
		SpaceHelpers:sendQuestUpdate(pPlayer, "@spacequest/" .. self.questType .. "/" .. self.questName .. failedTypeString)
	end

	-- Clean Up data last
	self:cleanUpQuestData(playerID)

	-- Fail the parent quest
	if (self.parentQuestType ~= "") then
		createEvent(200, self.parentQuestType .. "_" .. self.parentQuestName, "failQuest", pPlayer, "false")
	end

	-- Fail the side quest
	if (self.sideQuest and SpaceHelpers:isSpaceQuestActive(pPlayer, self.sideQuestType, self.sideQuestName)) then
		createEvent(200, self.sideQuestType .. "_" .. self.sideQuestName, "failQuest", pPlayer, "false")
	end

	if (self.sideQuest and (not self.failureSplitOnObjectiveOnly or notifyClient == "objective") and (self.sideQuestSplitType == self.SIDE_QUEST_SPLIT_TYPES.FAILURE or self.sideQuestSplitType == self.SIDE_QUEST_SPLIT_TYPES.BIDIRECTIONAL)) then
		self:triggerFailureSplitQuest(pPlayer)
	end
end

function SpaceRecoveryScreenplay:resetQuest(pPlayer)
	if (pPlayer == nil) then
		Logger:log(self.questName .. " Type: " .. self.questType .. " -- Failed to resetQuest due to pPlayer being nil.", LT_ERROR)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":resetQuest called -- QuestType: " .. self.questType .. " Quest Name: " .. self.questName)
	end

	-- Despawn Any ships
	self:despawnShips(pPlayer)

	-- Set Quest failed
	SpaceHelpers:failSpaceQuest(pPlayer, self.questType, self.questName, false)

	-- Remove any patrol points
	SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)

	-- Remove the zone entry observer
	dropObserver(ZONESWITCHED, self.className, "enteredZone", pPlayer)

	local playerID = SceneObject(pPlayer):getObjectID()

	local failedType = readData(playerID .. self.className .. ":failedType:")
	deleteData(playerID .. self.className .. ":failedType:")

	-- Clean Up data last
	self:cleanUpQuestData(playerID)
end

function SpaceRecoveryScreenplay:cleanUpQuestData(playerID)
	deleteData(playerID .. self.className .. ":failedType:")
	deleteData(playerID .. self.className .. ":recoveryShip:")
	deleteData(playerID .. self.className .. ":totalActiveWaves:")
	deleteData(playerID .. self.className .. ":activeWaveCount_1:")
	deleteData(playerID .. self.className .. ":activeWaveCount_2:")
	deleteData(playerID .. self.className .. ":attackWavePaused:")
	deleteData(playerID .. self.className .. ":attackShipsGroup:")
	deleteData(playerID .. self.className .. ":killCount:")

	deleteStringVectorSharedMemory(playerID .. self.className .. ":spawnedShips:")
	deleteStringVectorSharedMemory(playerID .. self.className .. ":attackShips:")
end

function SpaceRecoveryScreenplay:spawnActiveAreas()
	local areasTable = self.recoveryPoints

	for i = 1, #areasTable, 1 do
		local zoneName = self.questZone
		local x = areasTable[i].x
		local z = areasTable[i].z
		local y = areasTable[i].y
		-- The AI follows table order. Some missions use non-sequential escort numbers.
		local escortNumber = i

		if (not isZoneEnabled(zoneName)) then
			goto continue
		end

		local pQuestArea = spawnSpaceActiveArea(zoneName, "object/space_active_area.iff", x, z, y, areasTable[i].radius)

		if pQuestArea == nil then
			Logger:log(self.className .. ":spawnActiveAreas -- pQuestArea is nil.", LT_ERROR)
			return
		end

		local questAreaID = SceneObject(pQuestArea):getObjectID()

		-- Write the escort point number
		writeData(questAreaID .. ":" .. self.className, escortNumber)

		-- Add Entry Observer for ships
		createObserver(ENTEREDAREA, self.className, "notifyEnteredQuestArea", pQuestArea)

		if (self.DEBUG_SPACE_RECOVERY) then
			print(self.className .. ":spawnActiveAreas - Area Spawned ID: " .. questAreaID .. " Observer: " .. self.className .. ":notifyEnteredQuestArea -- Escort Point Number: " .. escortNumber)
			print("Location -- Zone: " .. zoneName .. " X: " .. x .. " Z: " .. z .. " Y: " .. y)
		end

		::continue::
	end
end

function SpaceRecoveryScreenplay:setupRecover(pPlayer)
	if (pPlayer == nil) then
		Logger:log(self.questName .. " Type: " .. self.questType .. " -- Failed to setupRecover due to pPlayer being nil.", LT_ERROR)
		return
	end

	local pGhost = CreatureObject(pPlayer):getPlayerObject()

	if (pGhost == nil or not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)) then
		return
	end

	local playerID = SceneObject(pPlayer):getObjectID()

	-- Mission Updates
	CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":arrival_phase_1")

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":setupEscort called -- QuestType: " .. self.questType .. " Quest Name: " .. self.questName)
	end

	-- Schedule the ship arrival
	createEvent(self.arrivalDelay * 1000, self.className, "spawnRecoveryShip", pPlayer, "")
end

function SpaceRecoveryScreenplay:spawnRecoveryShip(pPlayer)
	if (pPlayer == nil) then
		Logger:log(self.questName .. " Type: " .. self.questType .. " -- Failed to spawnRecoveryShip due to pPlayer being nil.", LT_ERROR)
		return
	end

	local playerID = SceneObject(pPlayer):getObjectID()
	if (not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)
			or SceneObject(pPlayer):getZoneName() ~= self.questZone
			or readData(playerID .. self.className .. ":recoveryShip:") ~= 0) then
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":spawnRecoveryShip called")
	end

	local pPlayerShip = SceneObject(pPlayer):getRootParent()

	if (pPlayerShip == nil or not SceneObject(pPlayerShip):isShipObject()) then
		Logger:log(self.className .. ":spawnRecoveryShip - pPlayerShip is nil.", LT_ERROR)
		return
	end
	local pGhost = CreatureObject(pPlayer):getPlayerObject()

	if (pGhost == nil) then
		return
	end

	-- Add Initial point to the player
	local recoverPoint = self.preRecoveryPoints[1]
	local startingPointName = recoverPoint.patrolPointName

	local waypointID = PlayerObject(pGhost):addWaypoint(self.questZone, "Mission Target", "Mission Target", recoverPoint.x, recoverPoint.z, recoverPoint.y, WAYPOINT_SPACE, true, true, WAYPOINTQUESTTASK)

	local pWaypoint = getSceneObject(waypointID)

	if (pWaypoint ~= nil) then
		WaypointObject(pWaypoint):setQuestDetails("@spacequest/" .. self.questType .. "/" .. self.questName .. ":title_d")
	end

	-- Store the waypointID on the player
	setQuestStatus(playerID .. ":" .. self.className .. ":waypointID", waypointID)

	--[[

		Build the escort path

	]]

	local totalPoints = 0
	local availablePoints = {}

	for i = 1, #self.preRecoveryPoints, 1 do
		table.insert(availablePoints, self.preRecoveryPoints[i].patrolPointName)
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. " -- Total Pre-Recovery Points: " .. #availablePoints)
	end

	--[[

			Spawn the Recovery Ship and Escorting Ships

	]]

	local escortingShips = self.escortShips
	local totalEscortingShips = #escortingShips
	local spawnLocation = SpaceHelpers:getRandomPositionInSphere(recoverPoint.x, recoverPoint.z, recoverPoint.y, 100, 200)

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":spawnEscortShip called -- Recover Ship: " .. self.recoverShip .. " Space Zone: " .. self.questZone .. " X: " .. spawnLocation.x .. " Z: " .. spawnLocation.z .. " Y: " .. spawnLocation.y)
	end

	-- Spawn the ship to be recovered
	local pShipAgent = spawnShipAgent(self.recoverShip, self.questZone, spawnLocation.x, spawnLocation.z, spawnLocation.y)

	if (pShipAgent == nil) then
		self:failQuest(pPlayer, "true")

		CreatureObject(pPlayer):sendSystemMessage("Quest failed due to the recovery ship failing to spawn.")
		return
	end

	local agentID = SceneObject(pShipAgent):getObjectID()

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. " -- Recover Ship Spawned: " .. ShipObject(pShipAgent):getShipName() .. " ID: " .. agentID)
	end

	-- Recovery Ship Observers
	createObserver(SHIPDESTROYED, self.className, "notifyRecoveryShipDestroyed", pShipAgent)
	createObserver(SHIPDISABLED, self.className, "notifyRecoveryShipDisabled", pShipAgent)

	-- Set as a mission-specific ship locked to the mission holder
	ShipAiAgent(pShipAgent):setMissionOwner(pPlayer)

	-- Set Fixed Patrol and escort flags
	ShipAiAgent(pShipAgent):setFixedPatrol()

	-- Create Ship Squadron
	ShipAiAgent(pShipAgent):createSquadron()

	-- Store recover ship ID
	writeData(playerID .. self.className .. ":recoveryShip:", agentID)

	if (self.recoveryConversationMobile ~= "") then
		ShipAiAgent(pShipAgent):setConversationMobile(self.recoveryConversationMobile)
	end

	-- Assign the flight path
	self:assignEscortPoints(pShipAgent, availablePoints)

	local shipIDs = {}

	-- Spawn Escorting Ships
	local escortSpawn = ShipObject(pShipAgent):getSpawnPointBehindShip(25, 75)

	for i = 1, totalEscortingShips, 1 do
		-- Spawn the ship to be recovered
		local pEscortShip = spawnShipAgent(escortingShips[i], self.questZone, escortSpawn[1], escortSpawn[2], escortSpawn[3])

		if (pEscortShip == nil) then
			goto continue
		end

		local escortID = SceneObject(pEscortShip):getObjectID()

		if (self.DEBUG_SPACE_RECOVERY) then
			print(self.className .. " -- Recover Escort Ship Spawned: " .. ShipObject(pEscortShip):getShipName() .. " ID: " .. escortID)
		end

		createObserver(SHIPDESTROYED, self.className, "notifyEscortShipDestroyed", pEscortShip)

		-- Set as a mission-specific ship locked to the mission holder
		ShipAiAgent(pEscortShip):setMissionOwner(pPlayer)

		-- Set Fixed Patrol and escort flags
		ShipAiAgent(pEscortShip):setFixedPatrol()

		-- Assign to Squadron of main ship
		ShipAiAgent(pEscortShip):assignToSquadron(pShipAgent)

		-- Assign the flight path
		self:assignEscortPoints(pEscortShip, availablePoints)

		-- Add to the list of shipIDs
		table.insert(shipIDs, escortID)

		::continue::
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":spawnEscortShip -- Storing Total Ship IDs: " .. #shipIDs)
	end

	-- Publish one complete marker list even if the last escort failed to spawn.
	CreatureObject(pPlayer):addSpaceMissionObject(agentID, #shipIDs == 0)
	for i, escortID in ipairs(shipIDs) do
		CreatureObject(pPlayer):addSpaceMissionObject(escortID, i == #shipIDs)
	end

	-- Store the spawned ship IDs
	writeStringVectorSharedMemory(playerID .. self.className .. ":spawnedShips:", shipIDs)

	-- Player effect for player
	CreatureObject(pPlayer):playEffect("clienteffect/ui_quest_spawn_escort.cef", "")

	-- Player escort arrival music
	CreatureObject(pPlayer):playMusicMessage("sound/mus_quest_escort_arrival.snd")

	-- Mission update
	CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":arrival_phase_2")
end

function SpaceRecoveryScreenplay:assignEscortPoints(pShipAgent, flightPath)
	if (pShipAgent == nil) then
		Logger:log(self.className .. ":assignEscortPoints -- pShipAgent is nil.", LT_ERROR)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":assignEscortPoints to -- Ship: " .. ShipObject(pShipAgent):getShipName() .. " Total Points to assign: " .. #flightPath)
	end

	ShipAiAgent(pShipAgent):assignFixedPatrolPointsTable(flightPath)
end

function SpaceRecoveryScreenplay:despawnShips(pPlayer)
	if (pPlayer == nil) then
		Logger:log(self.className .. ":despawnShips -- pPlayer is nil.", LT_ERROR)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":despawnShips called")
	end

	local playerID = SceneObject(pPlayer):getObjectID()

	for _, callback in ipairs({"checkRecoveryArrival", "setupRecover", "spawnRecoveryShip", "finishRecovery", "completeQuest", "failQuest"}) do
		cancelEvent(self.className, callback, pPlayer)
	end

	-- Destroy the recovery ship
	local recoveryShipID = readData(playerID .. self.className .. ":recoveryShip:")
	local pRecoveryShip = getSceneObject(recoveryShipID)

	-- Destroy the escort ships
	local shipIDs = readStringVectorSharedMemory(playerID .. self.className .. ":spawnedShips:")
	local attackShips = readStringVectorSharedMemory(playerID .. self.className .. ":attackShips:")

	for i = 1, #attackShips, 1 do
		table.insert(shipIDs, attackShips[i])
	end

	if (recoveryShipID ~= 0) then
		deleteData(recoveryShipID .. ":" .. self.className .. ":recoveryShipProgress:")
		CreatureObject(pPlayer):removeSpaceMissionObject(recoveryShipID, (#shipIDs == 0))
	end

	if (pRecoveryShip ~= nil and SceneObject(pRecoveryShip):isShipAiAgent() and ShipAiAgent(pRecoveryShip):getMissionOwnerID() == playerID) then
		for _, callback in ipairs({"startRecovery", "continueRecovery", "assignRecoveryPoints", "spawnAttackWave"}) do
			cancelEvent(self.className, callback, pRecoveryShip)
		end
		dropObserver(SHIPDESTROYED, self.className, "notifyRecoveryShipDestroyed", pRecoveryShip)
		dropObserver(SHIPDISABLED, self.className, "notifyRecoveryShipDisabled", pRecoveryShip)

		-- Make ship fly away first
		ShipObject(pRecoveryShip):setHyperspacing(true);

		local hyperspaceLocation = ShipObject(pRecoveryShip):getSpawnPointInFrontOfShip(2500, 8000)

		SceneObject(pRecoveryShip):setPosition(hyperspaceLocation[1], hyperspaceLocation[2], hyperspaceLocation[3])

		createEvent(2000, "SpaceHelpers", "delayedDestroyShipAgent", pRecoveryShip, "")
	end

	-- Destroy Any other ships that are spawned (escorts and wave attacks)
	for i = 1, #shipIDs, 1 do
		local shipID = tonumber(shipIDs[i])
		local pShipAgent = getSceneObject(shipID)

		-- Remove as Space Mission Object
		CreatureObject(pPlayer):removeSpaceMissionObject(shipID, (i == #shipIDs))

		deleteData(shipID .. self.className .. ":activeWaveAssignment:")

		if (pShipAgent == nil or not SceneObject(pShipAgent):isShipAiAgent() or ShipAiAgent(pShipAgent):getMissionOwnerID() ~= playerID) then
			goto continue
		end

		-- This function can all be used to despawn wave attack ships, check to remove both observers
		dropObserver(SHIPDESTROYED, self.className, "notifyEscortShipDestroyed", pShipAgent)
		dropObserver(SHIPDESTROYED, self.className, "notifyAttackShipDestroyed", pShipAgent)

		-- Make ship fly away first
		ShipObject(pShipAgent):setHyperspacing(true);

		local hyperspaceLocation = ShipObject(pShipAgent):getSpawnPointInFrontOfShip(2500, 8000)

		SceneObject(pShipAgent):setPosition(hyperspaceLocation[1], hyperspaceLocation[2], hyperspaceLocation[3])

		createEvent(2000, "SpaceHelpers", "delayedDestroyShipAgent", pShipAgent, "")

		::continue::
	end
end

function SpaceRecoveryScreenplay:startRecovery(pRecoveryShip)
	local pPlayer = currentRecoveryOwner(self, pRecoveryShip)
	if (pPlayer == nil) then
		return
	end
	if (ShipObject(pRecoveryShip):isShipDestroyed()) then
		self:notifyRecoveryShipDestroyed(pRecoveryShip)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":startRecovery -- Called for Recovered ShipAgent Object: " .. ShipObject(pRecoveryShip):getShipName() .. " Recovering Player: " .. SceneObject(pPlayer):getDisplayedName())
	end

	local tauntString = "@spacequest/" .. self.questType .. "/" .. self.questName .. ":capture_phase_1"

	ShipAiAgent(pRecoveryShip):tauntPlayer(pPlayer, tauntString)

	-- Docking Music
	CreatureObject(pPlayer):playMusicMessage("sound/mus_quest_theme_docking.snd")

	-- Capture Update
	CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":capture_started")

	createEvent(self.recoveryDelay * 1000, self.className, "continueRecovery", pRecoveryShip, "")

	SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)
end

function SpaceRecoveryScreenplay:continueRecovery(pRecoveryShip)
	local pPlayer = currentRecoveryOwner(self, pRecoveryShip)
	if (pPlayer == nil) then
		return
	end

	if (ShipObject(pRecoveryShip):isShipDestroyed()) then
		self:notifyRecoveryShipDestroyed(pRecoveryShip)
		return
	end

	local pPlayerShip = SceneObject(pPlayer):getRootParent()

	if (pPlayerShip == nil or not SceneObject(pPlayerShip):isShipObject()) then
		self:failQuest(pPlayer, true)
		return
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":continueRecovery -- Called for Destructed ShipAgent Object: " .. ShipObject(pRecoveryShip):getShipName() .. " Mission Owner: " .. SceneObject(pPlayer):getDisplayedName())
	end

	local tauntString = "@spacequest/" .. self.questType .. "/" .. self.questName .. ":capture_phase_2"

	ShipAiAgent(pRecoveryShip):tauntPlayer(pPlayer, tauntString)

	local recoveryAgentID = SceneObject(pRecoveryShip):getObjectID()

	-- Update quest journal
	SpaceHelpers:completeSpaceQuestTask(pPlayer, self.questType, self.questName, 2, false)
	SpaceHelpers:activateSpaceQuestTask(pPlayer, self.questType, self.questName, 3, true)

	-- Drop it as a mission object for now
	CreatureObject(pPlayer):removeSpaceMissionObject(recoveryAgentID, true)

	local playerShipFaction = SpaceHelpers:getPlayerShipFactionString(pPlayer)
	local playerFactionHash = getHashCode(playerShipFaction)

	if (self.DEBUG_SPACE_RECOVERY) then
		print("Setting Recovery Ship Faction to player ship faction string: " .. playerShipFaction .. " Faction Hash: " .. playerFactionHash)
	end

	-- Update the ships faction
	ShipObject(pRecoveryShip):setShipFactionString(playerShipFaction)

	ShipAiAgent(pRecoveryShip):swapSpaceFactionAssociations()
	ShipAiAgent(pRecoveryShip):addSpaceFactionAlly(playerFactionHash)
	ShipAiAgent(pRecoveryShip):removeSpaceFactionEnemy(playerFactionHash)

	-- Remove as enemy
	TangibleObject(pRecoveryShip):clearPvpStatusBit(AGGRESSIVE)
	ShipAiAgent(pRecoveryShip):removeEnemyShip(SceneObject(pPlayerShip):getObjectID())

	-- Give Ship Escort Flag
	ShipAiAgent(pRecoveryShip):setEscort()

	-- Set Escort Speed
	if (self.DEBUG_SPACE_RECOVERY) then
		ShipAiAgent(pRecoveryShip):setEscortSpeed(self.testEscortSpeed)
	else
		ShipAiAgent(pRecoveryShip):setEscortSpeed(self.escortSpeed)
	end

	-- Broadcast we are a friendly now
	TangibleObject(pRecoveryShip):broadcastPvpStatusBitmask()

	-- Repair the ship
	ShipAiAgent(pRecoveryShip):repairShipAgent(100)

	-- Assign the escort points
	createEvent(2000, self.className, "assignRecoveryPoints", pRecoveryShip, "")

	if (self.attackDelay > 0) then
		-- Schedule attack wave
		createEvent(self.attackDelay * 1000, self.className, "spawnAttackWave", pRecoveryShip, "")
	end
end

function SpaceRecoveryScreenplay:assignRecoveryPoints(pRecoveryShip)
	local pPlayer, missionOwnerID = currentRecoveryOwner(self, pRecoveryShip)
	if (pPlayer == nil) then
		return
	end

	if (ShipObject(pRecoveryShip):isShipDestroyed()) then
		self:notifyRecoveryShipDestroyed(pRecoveryShip)
		return
	elseif (ShipObject(pRecoveryShip):isShipDisabled()) then
		self:failQuest(pPlayer, true)
		return
	end

	local flightPath = self.recoveryPoints
	local totalPoints = #flightPath

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":assignRecoveryPoints to -- Ship: " .. ShipObject(pRecoveryShip):getShipName() .. " Total Points to assign: " .. totalPoints)
	end

	local pointsTable = {}

	for i = 1, totalPoints, 1 do
		table.insert(pointsTable, flightPath[i].patrolPointName)
	end

	ShipAiAgent(pRecoveryShip):assignFixedPatrolPointsTable(pointsTable)

	-- This function had no local for the agent id, so the addSpaceMissionObject call
	-- below read a nil global and errored out on every escort leg. The id was already
	-- being computed inline for writeData; hoist it, same as continueRecovery does (:621).
	local recoveryAgentID = SceneObject(pRecoveryShip):getObjectID()

	writeData(recoveryAgentID .. ":" .. self.className .. ":recoveryShipProgress:", totalPoints)

	-- Re-add to the mission object list
	CreatureObject(pPlayer):addSpaceMissionObject(recoveryAgentID, true)

	local pGhost = CreatureObject(pPlayer):getPlayerObject()

	-- Create waypoint for player showing escort destination
	if (pGhost ~= nil and totalPoints > 0) then
		local firstPoint = flightPath[1]

		-- Clear any existing waypoint
		SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)

		local waypointID = PlayerObject(pGhost):addWaypoint(self.questZone, "@spacequest/" .. self.questType .. "/" .. self.questName .. ":quest_escort_t", "", firstPoint.x, firstPoint.z, firstPoint.y, WAYPOINT_SPACE, true, true, WAYPOINTQUESTTASK)

		local pWaypoint = getSceneObject(waypointID)

		if (pWaypoint ~= nil) then
			WaypointObject(pWaypoint):setQuestDetails("@spacequest/" .. self.questType .. "/" .. self.questName .. ":title_d")
		end

		-- Store the waypointID for cleanup
		setQuestStatus(missionOwnerID .. ":" .. self.className .. ":waypointID", waypointID)

		if (self.DEBUG_SPACE_RECOVERY) then
			print(self.className .. ":assignRecoveryPoints -- Created escort waypoint for player at point 1")
		end
	end
end

function SpaceRecoveryScreenplay:spawnAttackWave(pRecoveryShip)
	local pPlayer, missionOwnerID = currentRecoveryOwner(self, pRecoveryShip)
	if (pPlayer == nil) then
		return
	end

	local pPlayerShip = SceneObject(pPlayer):getRootParent()

	if (pPlayerShip == nil or not SceneObject(pPlayerShip):isShipObject()) then
		Logger:log(self.className .. ":spawnAttackWave - pPlayerShip is nil.", LT_ERROR)
		self:failQuest(pPlayer, "true")
		return
	end

	-- Keep the two assignments stable even if the first wave is destroyed first.
	local waveSlot = 1
	if (readData(missionOwnerID .. self.className .. ":activeWaveCount_1:") > 0) then
		waveSlot = 2
		if (readData(missionOwnerID .. self.className .. ":activeWaveCount_2:") > 0) then
			-- Resume the timer on the next free slot, without forking a timer on every kill.
			writeData(missionOwnerID .. self.className .. ":attackWavePaused:", 1)
			return
		end
	end

	-- Send attack alert message
	CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":attack_notify")

	-- Player effect for player
	CreatureObject(pPlayer):playEffect("clienteffect/ui_quest_spawn_wave.cef", "")

	local x = SceneObject(pRecoveryShip):getPositionX()
	local z = SceneObject(pRecoveryShip):getPositionZ()
	local y = SceneObject(pRecoveryShip):getPositionY()
	local spawnZone = self.questZone

	local spawnLocation = ShipObject(pRecoveryShip):getSpawnPointInFrontOfShip(600, 1200)

	local spawnTable = {}
	local spawnTables = self.attackShips
	local attackShipsGroup = readData(missionOwnerID .. self.className .. ":attackShipsGroup:") + 1

	-- Check if we should use the next group of attack ships in the attackShips table
	if (attackShipsGroup > #spawnTables) then
		attackShipsGroup = 1
	end

	deleteData(missionOwnerID .. self.className .. ":attackShipsGroup:")
	writeData(missionOwnerID .. self.className .. ":attackShipsGroup:", attackShipsGroup)

	-- Get the proper table of ships
	spawnTable = self.attackShips[attackShipsGroup]

	-- The original escorts and subsequent attackers have independent observers.
	local newShipIDs = readStringVectorSharedMemory(missionOwnerID .. self.className .. ":attackShips:")
	local previousCount = #newShipIDs

	local playerFactionHash = SpaceHelpers:getPlayerSpaceFactionHash(pPlayer)

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":spawnAttackWave -- Spawn Table Size: " .. #spawnTable .. " Spawn Zone: " .. spawnZone .. " Player Faction Hash: " .. playerFactionHash .. " Active Wave Assignment: " .. waveSlot .. " Attack Ships Group Selection: " .. attackShipsGroup)
		print("Recovery Ship Position - x = " .. x .. " z = " .. z .. " y = " .. y .. " Spawn Position - x = " .. spawnLocation[1] .. " z = " .. spawnLocation[2] .. " y = " .. spawnLocation[3])

		drawClientPath(pRecoveryShip, x, z, y, spawnLocation[1], spawnLocation[2], spawnLocation[3])
	end

	local pSquadronLeader = nil

	for i = 1, #spawnTable, 1 do
		local pShipAgent = spawnShipAgent(spawnTable[i], spawnZone, spawnLocation[1], spawnLocation[2], spawnLocation[3], pRecoveryShip)

		if (pShipAgent == nil) then
			goto continue
		end

		-- Set as a mission-specific ship locked to the mission holder
		ShipAiAgent(pShipAgent):setMissionOwner(pPlayer)

		-- Set as a wave attack ship
		ShipAiAgent(pShipAgent):setWaveAttack()

		-- Ship attacking the escort ship should be hyperspaced out and destroyed, just in case make sure they are cleaned up
		ShipAiAgent(pShipAgent):setDespawnOnNoPlayerInRange(true)

		-- Add players faction as enemy
		ShipAiAgent(pShipAgent):addSpaceFactionEnemy(playerFactionHash)
		ShipAiAgent(pShipAgent):removeSpaceFactionAlly(playerFactionHash)

		-- Add kill observer
		createObserver(SHIPDESTROYED, self.className, "notifyAttackShipDestroyed", pShipAgent)

		local agentID = SceneObject(pShipAgent):getObjectID()

		if (pSquadronLeader == nil) then
			pSquadronLeader = pShipAgent
			ShipAiAgent(pShipAgent):createSquadron()
		else
			ShipAiAgent(pShipAgent):assignToSquadron(pSquadronLeader)
		end

		-- Add to the list of shipIDs
		table.insert(newShipIDs, agentID)

		writeData(agentID .. self.className .. ":activeWaveAssignment:", waveSlot)

		-- Add aggo and set the escort ship as ShipAgents Defender
		ShipAiAgent(pShipAgent):engageShipTarget(pRecoveryShip)

		::continue::
	end

	local spawnedCount = #newShipIDs - previousCount
	if (spawnedCount > 0) then
		deleteStringVectorSharedMemory(missionOwnerID .. self.className .. ":attackShips:")
		writeStringVectorSharedMemory(missionOwnerID .. self.className .. ":attackShips:", newShipIDs)
		writeData(missionOwnerID .. self.className .. ":activeWaveCount_" .. waveSlot .. ":", spawnedCount)
		for i = previousCount + 1, #newShipIDs do
			CreatureObject(pPlayer):addSpaceMissionObject(newShipIDs[i], i == #newShipIDs)
		end
	end

	-- Schedule next attack wave
	if (self.attackDelay > 0) then
		createEvent(self.attackDelay * 1000, self.className, "spawnAttackWave", pRecoveryShip, "")
	end

	-- Send Panic Message to Players
	ShipAiAgent(pRecoveryShip):tauntPlayer(pPlayer, "@spacequest/" .. self.questType .. "/" .. self.questName .. ":panic_" .. tostring(getRandomNumber(1, self.tauntData.panicCount)))
end

--[[

		Space Escort Observers

--]]

function SpaceRecoveryScreenplay:enteredZone(pPlayer, nill, zoneNameHash)
	if (pPlayer == nil) then
		return 0
	end

	if (not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)) then
		return 1
	end

	-- Launch can notify before the pilot has a ship parent. At that point
	-- isInYacht also returns true for a fighter. Check after the transfer.
	if (zoneNameHash == getHashCode(self.questZone)) then
		createEvent(4000, self.className, "checkRecoveryArrival", pPlayer, "")
	elseif (SpaceHelpers:isSpaceQuestTaskComplete(pPlayer, self.questType, self.questName, 0)) then
		createEvent(2000, self.className, "failQuest", pPlayer, "true")
		return 1
	end

	return 0
end

function SpaceRecoveryScreenplay:checkRecoveryArrival(pPlayer)
	if (pPlayer == nil or not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)
			or SceneObject(pPlayer):getZoneName() ~= self.questZone or SpaceHelpers:isInYacht(pPlayer)
			or SpaceHelpers:isSpaceQuestTaskComplete(pPlayer, self.questType, self.questName, 0)) then
		return
	end

	SpaceHelpers:completeSpaceQuestTask(pPlayer, self.questType, self.questName, 0, false)
	SpaceHelpers:activateSpaceQuestTask(pPlayer, self.questType, self.questName, 1, true)
	self:setupRecover(pPlayer)
end

function SpaceRecoveryScreenplay:notifyRecoveryShipDestroyed(pShipAgent, pKillerShip)
	local pPlayer, missionOwnerID = currentRecoveryOwner(self, pShipAgent)
	if (pPlayer == nil) then
		return 1
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":notifyRecoveryShipDestroyed -- Called for Destructed ShipAgent Object: " .. ShipObject(pShipAgent):getShipName() .. " Destructor: " .. SceneObject(pPlayer):getDisplayedName())
	end

	local recoveryAgentID = SceneObject(pShipAgent):getObjectID()
	writeData(missionOwnerID .. self.className .. ":failedType:", 1)

	-- Remove agent as mission object
	CreatureObject(pPlayer):removeSpaceMissionObject(recoveryAgentID, true)

	-- Quest Update
	SpaceHelpers:sendQuestUpdate(pPlayer, "@space/quest:warpout_failure")

	createEvent(2000, self.className, "finishRecovery", pPlayer, string.format("%.0f", recoveryAgentID))

	return 1
end

function SpaceRecoveryScreenplay:notifyRecoveryShipDisabled(pShipAgent, pAttackerShip)
	-- The attacker can be another ship. Always notify the assignment owner.
	local pPlayer = currentRecoveryOwner(self, pShipAgent)
	if (pPlayer == nil or SpaceHelpers:isSpaceQuestTaskComplete(pPlayer, self.questType, self.questName, 1)) then
		return 1
	end

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":notifyRecoveryShipDisabled -- Called for Disabled ShipAgent Object: " .. ShipObject(pShipAgent):getShipName() .. " Mission Owner: " .. SceneObject(pPlayer):getDisplayedName())
	end

	-- Boarding starts later. Tell the pilot to stop shooting immediately.
	CreatureObject(pPlayer):sendSystemMessage("Recovery target disabled. Cease fire while the boarding team takes control.")
	local tauntString = "@spacequest/" .. self.questType .. "/" .. self.questName .. ":angry_disable"

	ShipAiAgent(pShipAgent):tauntPlayer(pPlayer, tauntString)

	-- Update quest journal
	SpaceHelpers:completeSpaceQuestTask(pPlayer, self.questType, self.questName, 1, false)
	SpaceHelpers:activateSpaceQuestTask(pPlayer, self.questType, self.questName, 2, true)

	createEvent(self.recoveryDelay * 1000, self.className, "startRecovery", pShipAgent, "")

	return 1
end

-- Ignore duplicate destruction notifications and ships from earlier attempts.
local function removeTrackedShip(key, shipID)
	local ships = readStringVectorSharedMemory(key)
	for i = 1, #ships do
		if (tonumber(ships[i]) == shipID) then
			table.remove(ships, i)
			deleteStringVectorSharedMemory(key)
			if (#ships > 0) then
				writeStringVectorSharedMemory(key, ships)
			end
			return #ships
		end
	end
	return nil
end

function SpaceRecoveryScreenplay:notifyEscortShipDestroyed(pShipAgent, pKillerShip)
	if (pShipAgent == nil or not SceneObject(pShipAgent):isShipAiAgent()) then
		return 1
	end

	local missionOwnerID = ShipAiAgent(pShipAgent):getMissionOwnerID()
	local pPlayer = getSceneObject(missionOwnerID)

	if (pPlayer == nil or not SceneObject(pPlayer):isPlayerCreature()
			or not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)
			or recoverySettled(self, pPlayer, missionOwnerID)) then
		return 1
	end

	local shipAgentID = SceneObject(pShipAgent):getObjectID()
	local remaining = removeTrackedShip(missionOwnerID .. self.className .. ":spawnedShips:", shipAgentID)
	if (remaining == nil) then
		return 1
	end

	-- Update Kill Count
	local killCount = readData(missionOwnerID .. self.className .. ":killCount:")
	deleteData(missionOwnerID .. self.className .. ":killCount:")

	killCount = killCount + 1

	writeData(missionOwnerID .. self.className .. ":killCount:", killCount)

	-- Remove agent as mission object
	CreatureObject(pPlayer):removeSpaceMissionObject(shipAgentID, true)

	if (remaining > 0) then
		local messageString = LuaStringIdChatParameter("@spacequest/" .. self.questType .. "/" .. self.questName .. ":escort_remaining")
		messageString:setDI(remaining)

		CreatureObject(pPlayer):sendSystemMessage(messageString:_getObject())
	else
		-- Send attack over message
		CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":escort_wiped_out")

		CreatureObject(pPlayer):playEffect("clienteffect/ui_quest_destroyed_all.cef", "")
	end

	return 1
end

function SpaceRecoveryScreenplay:notifyAttackShipDestroyed(pShipAgent, pKillerShip)
	if (pShipAgent == nil or not SceneObject(pShipAgent):isShipAiAgent()) then
		return 1
	end

	local missionOwnerID = ShipAiAgent(pShipAgent):getMissionOwnerID()
	local pPlayer = getSceneObject(missionOwnerID)

	if (pPlayer == nil or not SceneObject(pPlayer):isPlayerCreature()
			or not SpaceHelpers:isSpaceQuestActive(pPlayer, self.questType, self.questName)
			or recoverySettled(self, pPlayer, missionOwnerID)) then
		return 1
	end

	local shipAgentID = SceneObject(pShipAgent):getObjectID()
	local agentsWave = readData(shipAgentID .. self.className .. ":activeWaveAssignment:")
	if (agentsWave == 0) then
		return 1
	end

	local recoveryShipID = readData(missionOwnerID .. self.className .. ":recoveryShip:")
	local pRecoveryShip = getSceneObject(recoveryShipID)

	if (pRecoveryShip == nil or not SceneObject(pRecoveryShip):isShipAiAgent()) then
		self:failQuest(pPlayer)
		return 1
	end

	local remaining = removeTrackedShip(missionOwnerID .. self.className .. ":attackShips:", shipAgentID)
	if (remaining == nil) then
		return 1
	end

	local killCount = readData(missionOwnerID .. self.className .. ":killCount:")
	deleteData(missionOwnerID .. self.className .. ":killCount:")
	writeData(missionOwnerID .. self.className .. ":killCount:", killCount + 1)

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":notifyAttackShipDestroyed - Ship Destoyed: " .. SceneObject(pShipAgent):getDisplayedName() .. " Quest Owner Name: " .. SceneObject(pPlayer):getDisplayedName())
	end

	-- Remove agent as mission object
	CreatureObject(pPlayer):removeSpaceMissionObject(shipAgentID, true)

	if (remaining > 0) then
		local messageString = LuaStringIdChatParameter("@space/quest:destroy_duty_targets_remaining")
		messageString:setDI(remaining)

		CreatureObject(pPlayer):sendSystemMessage(messageString:_getObject())
	else
		-- Player Notifications
		CreatureObject(pPlayer):playEffect("clienteffect/ui_quest_destroyed_wave.cef", "")
		CreatureObject(pPlayer):sendSystemMessage("@spacequest/" .. self.questType .. "/" .. self.questName .. ":attack_stopped")

		-- Send thank you
		ShipAiAgent(pRecoveryShip):tauntPlayer(pPlayer, "@spacequest/" .. self.questType .. "/" .. self.questName .. ":thanks_" .. tostring(getRandomNumber(1, self.tauntData.thanksCount)))
	end

	deleteData(shipAgentID .. self.className .. ":activeWaveAssignment:")
	local waveKey = missionOwnerID .. self.className .. ":activeWaveCount_" .. agentsWave .. ":"
	local waveCount = readData(waveKey)
	deleteData(waveKey)
	if (waveCount > 1) then
		writeData(waveKey, waveCount - 1)
	elseif (readData(missionOwnerID .. self.className .. ":attackWavePaused:") == 1) then
		deleteData(missionOwnerID .. self.className .. ":attackWavePaused:")
		if (self.attackDelay > 0) then
			createEvent(self.attackDelay * 1000, self.className, "spawnAttackWave", pRecoveryShip, "")
		end
	end

	return 1
end

function SpaceRecoveryScreenplay:notifyEnteredQuestArea(pActiveArea, pShip)
	if (pActiveArea == nil) then
		return 0
	end

	local pPlayer, missionOwnerID = currentRecoveryOwner(self, pShip)
	if (pPlayer == nil) then
		return 0
	end

	local shipAgentID = SceneObject(pShip):getObjectID()
	local shipProgress = readData(shipAgentID .. ":" .. self.className .. ":recoveryShipProgress:")
	local routeIndex = readData(SceneObject(pActiveArea):getObjectID() .. ":" .. self.className)
	if (shipProgress <= 0 or routeIndex ~= #self.recoveryPoints - shipProgress + 1) then
		return 0
	end
	if (ShipObject(pShip):isShipDestroyed()) then
		self:notifyRecoveryShipDestroyed(pShip)
		return 0
	end
	deleteData(shipAgentID .. ":" .. self.className .. ":recoveryShipProgress:")

	shipProgress = shipProgress - 1

	if (self.DEBUG_SPACE_RECOVERY) then
		print(self.className .. ":notifyEnteredQuestArea - Recovery Ship: " .. SceneObject(pShip):getDisplayedName() .. " Player Escorting: " .. SceneObject(pPlayer):getDisplayedName() .. " Recovery Progress: " .. shipProgress)
	end

	-- Escort is not complete
	if (shipProgress > 0) then
		-- Write the escort ships progress
		writeData(shipAgentID .. ":" .. self.className .. ":recoveryShipProgress:", shipProgress)

		-- Update waypoint to next recovery point
		local pGhost = CreatureObject(pPlayer):getPlayerObject()

		if (pGhost ~= nil) then
			local flightPath = self.recoveryPoints
			local totalPoints = #flightPath
			local nextPointIndex = totalPoints - shipProgress + 1

			if (nextPointIndex <= totalPoints) then
				local nextPoint = flightPath[nextPointIndex]

				-- Clear existing waypoint
				SpaceHelpers:clearQuestWaypoint(pPlayer, self.className)

				local waypointID = PlayerObject(pGhost):addWaypoint(self.questZone, "@spacequest/" .. self.questType .. "/" .. self.questName .. ":quest_escort_t", "", nextPoint.x, nextPoint.z, nextPoint.y, WAYPOINT_SPACE, true, true, WAYPOINTQUESTTASK)

				local pWaypoint = getSceneObject(waypointID)

				if (pWaypoint ~= nil) then
					WaypointObject(pWaypoint):setQuestDetails("@spacequest/" .. self.questType .. "/" .. self.questName .. ":title_d")
				end

				-- Store the waypointID for cleanup
				setQuestStatus(missionOwnerID .. ":" .. self.className .. ":waypointID", waypointID)

				if (self.DEBUG_SPACE_RECOVERY) then
					print(self.className .. ":notifyEnteredQuestArea -- Updated waypoint to point " .. nextPointIndex)
				end
			end
		end

		return 0
	end

	-- Complete the quest final task 3
	SpaceHelpers:completeSpaceQuestTask(pPlayer, self.questType, self.questName, 3, false)

	local questUpdate = LuaStringIdChatParameter("@spacequest/" .. self.questType .. "/" .. self.questName .. ":quest_update")
	questUpdate:setTO("@spacequest/" .. self.questType .. "/" .. self.questName .. ":recovery_success")

	CreatureObject(pPlayer):sendSystemMessage(questUpdate:_getObject())

	-- Send Complete Message to Player & Group
	ShipAiAgent(pShip):tauntPlayer(pPlayer, "@spacequest/" .. self.questType .. "/" .. self.questName .. ":complete")

	-- Complete quest
	createEvent(1000, self.className, "finishRecovery", pPlayer, string.format("%.0f", shipAgentID))

	return 0
end
