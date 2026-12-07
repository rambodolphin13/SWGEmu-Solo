-- Living World, phase A spike. See docs/living-world/LAYER-1-SPEC.md, section 10.
-- Throwaway test code: answers the five phase A questions in the Mos Eisley cantina.
--
--   A1  looks:   three residents (hair / hair / no hair) stand in the cantina main room.
--   A2  perform: one dances, one plays music; "lw report" says whether they still are.
--   A3  waking:  an active area on the cantina building counts players entering and leaving,
--                and the dancer greets whoever comes in.
--   A4  chat:    entering adds a SPATIALCHATSENT observer to the player; "lw ping" is answered.
--   A5  cost:    "lw spawn N" adds N residents, "lw tick" times one director-style pass over
--                every live resident, "lw clear" removes the extras. A 30 s tick logs its time.
--
-- Chat commands (say them out loud inside the cantina):
--   lw ping | lw report | lw spawn <n> | lw tick | lw clear | lw dance
-- Every answer starts with "lw-" so test scenarios can match it.
--
-- Turn off by setting enabled = false (or removing the include) and restarting.

LivingWorldSpike = ScreenPlay:new {
	numberOfActs = 1,
	enabled = true,

	planet = "tatooine",
	mainCell = 1082877, -- Mos Eisley cantina main room (tatooine_mos_eisley.lua puts r3_1 and a businessman here)
	floorZ = -0.894992,
	areaRadius = 60,
	tickMs = 30 * 1000,
	maxExtra = 80,

	residents = {
		{ key = "dancer", template = "lw_spike_human_male", name = "Kaelor Vund", x = 18.0, y = 1.0, heading = 270, activity = "dance" },
		{ key = "musician", template = "lw_spike_human_female", name = "Tamsin Orrel", x = 18.0, y = -2.5, heading = 270, activity = "music" },
		{ key = "barfly", template = "lw_spike_bald_male", name = "Dorn Hallick", x = 12.5, y = 3.0, heading = 180, activity = "drink" },
	},
}

registerScreenPlay("LivingWorldSpike", true)

function LivingWorldSpike:log(msg)
	logLua(LT_LOG, "[LivingWorld] " .. msg)
end

function LivingWorldSpike:start()
	if (not self.enabled or not isZoneEnabled(self.planet)) then
		return
	end

	self:clearAll()

	for i = 1, #self.residents, 1 do
		self:spawnResident(self.residents[i])
	end

	self:spawnArea()

	createEvent(self.tickMs, "LivingWorldSpike", "periodicTick", nil, "")
	self:log("spike started")
end

-- Residents --------------------------------------------------------------------------------

function LivingWorldSpike:spawnResident(r)
	local pNpc = spawnMobile(self.planet, r.template, 0, r.x, self.floorZ, r.y, r.heading, self.mainCell)

	if (pNpc == nil) then
		self:log("spawn failed: " .. r.template)
		return nil
	end

	SceneObject(pNpc):setCustomObjectName(r.name)
	local oid = SceneObject(pNpc):getObjectID()
	writeData("lw:spike:main:" .. r.key, oid)
	writeStringData("lw:spike:activity:" .. oid, r.activity)

	createEvent(3000, "LivingWorldSpike", "startActivity", pNpc, "")
	self:log("spawned " .. r.name .. " (" .. r.template .. ") oid " .. oid)
	return pNpc
end

function LivingWorldSpike:startActivity(pNpc)
	if (pNpc == nil) then
		return
	end

	local activity = readStringData("lw:spike:activity:" .. SceneObject(pNpc):getObjectID())

	if (activity == "dance") then
		if (not CreatureObject(pNpc):isDancing()) then
			CreatureObject(pNpc):startDance("popular")
		end
	elseif (activity == "music") then
		if (not CreatureObject(pNpc):isPlayingMusic()) then
			CreatureObject(pNpc):startMusic("starwars1", "slitherhorn")
		end
	elseif (activity == "drink") then
		CreatureObject(pNpc):setMoodString("npc_standing_drinking")
	elseif (activity == "sit") then
		CreatureObject(pNpc):setMoodString("npc_sitting_chair")
	end
end

function LivingWorldSpike:getMain(key)
	local oid = readData("lw:spike:main:" .. key)

	if (oid == nil or oid == 0) then
		return nil
	end

	return getSceneObject(oid)
end

function LivingWorldSpike:speaker()
	return self:getMain("dancer") or self:getMain("musician") or self:getMain("barfly")
end

function LivingWorldSpike:say(text)
	local pNpc = self:speaker()

	if (pNpc ~= nil) then
		spatialChat(pNpc, text)
	end

	self:log("said: " .. text)
end

-- A3: waking -------------------------------------------------------------------------------

function LivingWorldSpike:spawnArea()
	local pCell = getSceneObject(self.mainCell)

	if (pCell == nil) then
		self:log("cantina cell " .. self.mainCell .. " not found")
		return
	end

	local pBuilding = SceneObject(pCell):getParent()

	if (pBuilding == nil) then
		self:log("cantina building not found")
		return
	end

	local x = SceneObject(pBuilding):getWorldPositionX()
	local z = SceneObject(pBuilding):getWorldPositionZ()
	local y = SceneObject(pBuilding):getWorldPositionY()

	local pArea = spawnActiveArea(self.planet, "object/active_area.iff", x, z, y, self.areaRadius, 0)

	if (pArea == nil) then
		self:log("active area failed")
		return
	end

	createObserver(ENTEREDAREA, "LivingWorldSpike", "onEnter", pArea)
	createObserver(EXITEDAREA, "LivingWorldSpike", "onExit", pArea)
	writeData("lw:spike:area", SceneObject(pArea):getObjectID())
	writeStringData("lw:spike:building", string.format("%.1f %.1f %.1f", x, y, z))
	self:log(string.format("area on cantina building %d at %.1f %.1f (z %.1f), radius %d", SceneObject(pBuilding):getObjectID(), x, y, z, self.areaRadius))
end

function LivingWorldSpike:onEnter(pArea, pObject)
	if (pObject == nil or not SceneObject(pObject):isPlayerCreature()) then
		return 0
	end

	writeData("lw:spike:enters", readData("lw:spike:enters") + 1)
	local name = CreatureObject(pObject):getFirstName()
	self:log("enter: " .. name .. " parent " .. SceneObject(pObject):getParentID())

	local oid = SceneObject(pObject):getObjectID()

	if (readData("lw:spike:chatobs:" .. oid) ~= 1) then
		createObserver(SPATIALCHATSENT, "LivingWorldSpike", "onChat", pObject)
		writeData("lw:spike:chatobs:" .. oid, 1)
	end

	self:say("lw-greet hey " .. name .. ", welcome in")
	return 0
end

function LivingWorldSpike:onExit(pArea, pObject)
	if (pObject == nil or not SceneObject(pObject):isPlayerCreature()) then
		return 0
	end

	writeData("lw:spike:exits", readData("lw:spike:exits") + 1)
	self:log("exit: " .. CreatureObject(pObject):getFirstName())
	return 0
end

-- A4: chat ---------------------------------------------------------------------------------

function LivingWorldSpike:onChat(pPlayer, pChatMessage)
	if (pPlayer == nil or pChatMessage == nil) then
		return 0
	end

	local msg = getChatMessage(pChatMessage)

	if (msg == nil) then
		return 0
	end

	writeData("lw:spike:chats", readData("lw:spike:chats") + 1)
	local lower = string.lower(msg)

	if (string.sub(lower, 1, 3) ~= "lw ") then
		return 0
	end

	local words = {}
	for w in string.gmatch(lower, "%S+") do
		table.insert(words, w)
	end

	local cmd = words[2] or ""

	if (cmd == "ping") then
		self:say("lw-pong heard: " .. msg)
	elseif (cmd == "report") then
		self:say(self:report())
	elseif (cmd == "spawn") then
		local n = tonumber(words[3] or "10") or 10
		local made = self:spawnExtras(n)
		self:say("lw-spawned " .. made .. " live=" .. self:liveCount())
	elseif (cmd == "tick") then
		local live, ms = self:runTick()
		self:say("lw-tick live=" .. live .. " ms=" .. ms)
	elseif (cmd == "clear") then
		self:clearExtras()
		self:say("lw-cleared live=" .. self:liveCount())
	elseif (cmd == "dance") then
		for i = 1, #self.residents, 1 do
			local pNpc = self:getMain(self.residents[i].key)
			if (pNpc ~= nil) then
				self:startActivity(pNpc)
			end
		end
		self:say("lw-dance restarted")
	end

	return 0
end

function LivingWorldSpike:report()
	local dancing, music = "none", "none"
	local pDancer = self:getMain("dancer")
	local pMusician = self:getMain("musician")

	if (pDancer ~= nil) then
		dancing = CreatureObject(pDancer):isDancing() and "yes" or "no"
	end

	if (pMusician ~= nil) then
		music = CreatureObject(pMusician):isPlayingMusic() and "yes" or "no"
	end

	return "lw-report enters=" .. readData("lw:spike:enters") .. " exits=" .. readData("lw:spike:exits") ..
		" chats=" .. readData("lw:spike:chats") .. " live=" .. self:liveCount() ..
		" dancing=" .. dancing .. " music=" .. music .. " building=" .. readStringData("lw:spike:building") ..
		" lastTickMs=" .. readData("lw:spike:lastTickMs")
end

-- A5: cost ---------------------------------------------------------------------------------

function LivingWorldSpike:spawnExtras(n)
	local count = readData("lw:spike:extraN")
	local made = 0
	local templates = { "lw_spike_human_male", "lw_spike_human_female", "lw_spike_bald_male" }
	local activities = { "dance", "drink", "sit", "music" }

	for i = 1, n, 1 do
		if (count >= self.maxExtra) then
			break
		end

		local x = 4 + getRandomNumber(0, 2000) / 100
		local y = -7 + getRandomNumber(0, 1400) / 100
		local pNpc = spawnMobile(self.planet, templates[(count % 3) + 1], 0, x, self.floorZ, y, getRandomNumber(0, 359), self.mainCell)

		if (pNpc ~= nil) then
			count = count + 1
			made = made + 1
			local oid = SceneObject(pNpc):getObjectID()
			SceneObject(pNpc):setCustomObjectName("Extra " .. count)
			writeData("lw:spike:extra:" .. count, oid)
			writeStringData("lw:spike:activity:" .. oid, activities[(count % 4) + 1])
			createEvent(1000 + getRandomNumber(0, 3000), "LivingWorldSpike", "startActivity", pNpc, "")
		end
	end

	writeData("lw:spike:extraN", count)
	return made
end

function LivingWorldSpike:liveCount()
	local live = 0

	for i = 1, #self.residents, 1 do
		if (self:getMain(self.residents[i].key) ~= nil) then
			live = live + 1
		end
	end

	local n = readData("lw:spike:extraN")

	for i = 1, n, 1 do
		local oid = readData("lw:spike:extra:" .. i)
		if (oid ~= 0 and getSceneObject(oid) ~= nil) then
			live = live + 1
		end
	end

	return live
end

-- One director-style pass: what phase B's 30 s tick will do per live resident.
function LivingWorldSpike:runTick()
	local t0 = getTimestampMilli()
	local oids = {}

	for i = 1, #self.residents, 1 do
		table.insert(oids, readData("lw:spike:main:" .. self.residents[i].key))
	end

	local n = readData("lw:spike:extraN")

	for i = 1, n, 1 do
		table.insert(oids, readData("lw:spike:extra:" .. i))
	end

	local live = 0

	for i = 1, #oids, 1 do
		local pNpc = (oids[i] ~= 0) and getSceneObject(oids[i]) or nil

		if (pNpc ~= nil) then
			live = live + 1
			local activity = readStringData("lw:spike:activity:" .. oids[i])
			-- schedule hash, as phase B will compute per resident and shift
			local h = getHashCode("lw" .. oids[i] .. ":" .. math.floor(getTimestamp() / 1200))

			if (activity == "dance" and not CreatureObject(pNpc):isDancing()) then
				CreatureObject(pNpc):startDance("popular")
			elseif (activity == "music" and not CreatureObject(pNpc):isPlayingMusic()) then
				CreatureObject(pNpc):startMusic("starwars1", "slitherhorn")
			elseif (activity == "drink" and CreatureObject(pNpc):getMoodString() ~= "npc_standing_drinking") then
				CreatureObject(pNpc):setMoodString("npc_standing_drinking")
			elseif (activity == "sit" and CreatureObject(pNpc):getMoodString() ~= "npc_sitting_chair") then
				CreatureObject(pNpc):setMoodString("npc_sitting_chair")
			end

			local players = SceneObject(pNpc):getPlayersInRange(40)
			if (h % 7 == 0 and players ~= nil and #players > 0) then
				-- would pick a chat line here
			end
		end
	end

	local ms = getTimestampMilli() - t0
	writeData("lw:spike:lastTickMs", ms)
	return live, ms
end

function LivingWorldSpike:periodicTick()
	local live, ms = self:runTick()
	self:log("tick live=" .. live .. " ms=" .. ms)
	createEvent(self.tickMs, "LivingWorldSpike", "periodicTick", nil, "")
end

-- Cleanup ----------------------------------------------------------------------------------

function LivingWorldSpike:destroyOid(oid)
	if (oid == nil or oid == 0) then
		return
	end

	local pObj = getSceneObject(oid)

	if (pObj ~= nil) then
		SceneObject(pObj):destroyObjectFromWorld()
	end
end

function LivingWorldSpike:clearExtras()
	local n = readData("lw:spike:extraN")

	for i = 1, n, 1 do
		self:destroyOid(readData("lw:spike:extra:" .. i))
		deleteData("lw:spike:extra:" .. i)
	end

	writeData("lw:spike:extraN", 0)
end

function LivingWorldSpike:clearAll()
	self:clearExtras()

	for i = 1, #self.residents, 1 do
		self:destroyOid(readData("lw:spike:main:" .. self.residents[i].key))
		deleteData("lw:spike:main:" .. self.residents[i].key)
	end

	self:destroyOid(readData("lw:spike:area"))
	deleteData("lw:spike:area")
	writeData("lw:spike:enters", 0)
	writeData("lw:spike:exits", 0)
	writeData("lw:spike:chats", 0)
end
