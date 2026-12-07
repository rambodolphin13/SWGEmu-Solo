-- Living World director (docs/living-world/LAYER-1-SPEC.md, sections 6 and 7).
--
-- Residents exist only where a player is: each venue has an active area, and a venue is awake while a player is
-- inside (plus a grace period). Every tick the director works out who should be where (schedule.lua, the same
-- answer `swg living who` gives), spawns arrivals, despawns leavers, restarts stopped performances and runs chat.
--
-- Test commands, said out loud inside a venue (answered as a system message, prefixed "lw-"):
--   lw who [t]  placed/online counts and the plan checksum, now or at unix time t (compare with `swg living who`)
--   lw report   live residents, awake venues
--   lw tick     run a tick now
--   lw memory   which residents remember you
--   lw why <id> why a resident is or isn't live right now (e.g. lw why mo07)
--   lw levels [t] sum of all residents' progression levels and how many are master, now or at unix time t
-- Controls (GMs only; docs/living-world/LAYER-1-SPEC.md section 11.1):
--   lw pause    despawn every resident and spawn nobody until resume or a server restart
--   lw resume   back to normal at once
--   lw cleanup  despawn every resident and clear the director's per-resident state (what start() does)
--   lw forget   (testing) residents may greet you again today; who you have met is kept; milestones may be announced again
--   lw clock at HH:MM [+Nd] | reset   (testing) the schedule clock reads HH:MM today (or N days ahead) for 15 min
--   lw hunt     (phase C spike) a hunter and a womp rat spawn beside you 6 s later and fight; polls report
--               both sides' health and whether you got any XP (works once you have entered a venue this session)

includeFile("../custom_scripts/living_world/config.lua")
includeFile("../custom_scripts/living_world/schedule.lua")
includeFile("../custom_scripts/living_world/chat/corpus.lua")
includeFile("../custom_scripts/living_world/rosters/mos_eisley.lua")
includeFile("../custom_scripts/living_world/venues/mos_eisley.lua")

LivingWorldDirector = ScreenPlay:new {
	numberOfActs = 1,
	city = "mos_eisley",
}

registerScreenPlay("LivingWorldDirector", true)

-- Helpers ----------------------------------------------------------------------------------------

function LivingWorldDirector:log(msg, always)
	if (always or LivingWorldConfig.debug) then
		logLua(LT_LOG, "[LivingWorld] " .. msg)
	end
end

function LivingWorldDirector:roster()
	return LivingWorldRoster_mos_eisley
end

function LivingWorldDirector:venues()
	return LivingWorldVenues_mos_eisley.venues
end

function LivingWorldDirector:planet()
	return LivingWorldVenues_mos_eisley.planet
end

-- Schedule clock: real time, plus config clockOffsetHours, plus a GM test shift (`lw clock at HH:MM`) that
-- expires on its own after LivingWorldDirector.clockShiftSeconds so a forgotten test can't leave it shifted.
LivingWorldDirector.clockShiftSeconds = 900

function LivingWorldDirector:clockShift()
	if (readData("lw:clockUntil") > os.time()) then
		return readData("lw:clockShift")
	end

	return 0
end

function LivingWorldDirector:clock()
	local t = LivingWorldSchedule.now(LivingWorldConfig.clockOffsetHours) + self:clockShift()
	return t, os.date("*t", t)
end

function LivingWorldDirector:resident(rid)
	for _, res in ipairs(self:roster().residents) do
		if (res.id == rid) then
			return res
		end
	end

	return nil
end

function LivingWorldDirector:pick(list, salt)
	if (list == nil or #list == 0) then
		return nil
	end

	if (salt ~= nil) then
		return list[LivingWorldSchedule.hash(salt) % #list + 1]
	end

	return list[getRandomNumber(1, #list)]
end

function LivingWorldDirector:plan(t)
	if (LivingWorldConfig.scheduleMode == "off") then
		local everyone = { seed = self:roster().seed, residents = {} }

		for _, res in ipairs(self:roster().residents) do
			table.insert(everyone.residents, { id = res.id, archetype = res.archetype, schedule = "always" })
		end

		local plan = LivingWorldSchedule.assign(everyone, self:venues(), t)

		for _, p in ipairs(plan) do
			p.res = self:resident(p.res.id)
		end

		return plan
	end

	return LivingWorldSchedule.assign(self:roster(), self:venues(), t)
end

-- Live residents -----------------------------------------------------------------------------------

function LivingWorldDirector:liveNpc(rid)
	local oid = readData("lw:live:" .. rid)

	if (oid == nil or oid == 0) then
		return nil
	end

	return getSceneObject(oid)
end

function LivingWorldDirector:liveIn(venue)
	local out = {}

	for _, res in ipairs(self:roster().residents) do
		local pNpc = self:liveNpc(res.id)
		local at = readStringData("lw:at:" .. res.id)

		if (pNpc ~= nil and at ~= nil and string.find(at, venue .. ":", 1, true) == 1) then
			table.insert(out, { res = res, npc = pNpc })
		end
	end

	return out
end

function LivingWorldDirector:liveCount()
	local n = 0

	for _, res in ipairs(self:roster().residents) do
		if (self:liveNpc(res.id) ~= nil) then
			n = n + 1
		end
	end

	return n
end

function LivingWorldDirector:forget(rid)
	local oid = readData("lw:live:" .. rid)

	if (oid ~= nil and oid ~= 0) then
		deleteStringData("lw:rid:" .. oid)
	end

	deleteData("lw:live:" .. rid)
	deleteStringData("lw:at:" .. rid)
	deleteStringData("lw:act:" .. rid)
end

function LivingWorldDirector:despawn(rid)
	local pNpc = self:liveNpc(rid)

	if (pNpc ~= nil) then
		-- a musician's slitherhorn/nalargon sits on the floor and would stay behind
		CreatureObject(pNpc):removeSpawnedInstruments()
		SceneObject(pNpc):destroyObjectFromWorld()
	end

	self:forget(rid)
	self:log("despawned " .. rid)
end

-- Phase C spike (LAYER-1-SPEC.md section 10): can a resident fight a creature? ----------------------------

function LivingWorldDirector:huntStart(pPlayer)
	if (pPlayer == nil) then
		return
	end

	local creo = CreatureObject(pPlayer)

	if (SceneObject(pPlayer):getParentID() ~= 0) then
		creo:sendSystemMessage("lw-hunt refused: stand outdoors")
		return
	end

	local planet = SceneObject(pPlayer):getZoneName()
	local x = SceneObject(pPlayer):getWorldPositionX()
	local z = SceneObject(pPlayer):getWorldPositionZ()
	local y = SceneObject(pPlayer):getWorldPositionY()
	local pHunter = spawnMobile(planet, "lw_spike_hunter", 0, x + 8, z, y, 0, 0)
	local pRat = spawnMobile(planet, "womp_rat", 0, x + 8, z, y + 14, 180, 0)

	if (pHunter == nil or pRat == nil) then
		creo:sendSystemMessage("lw-hunt failed: spawn")
		return
	end

	writeData("lw:hunt:hunter", SceneObject(pHunter):getObjectID())
	writeData("lw:hunt:rat", SceneObject(pRat):getObjectID())
	writeData("lw:hunt:startXp", self:combatXp(pPlayer))
	CreatureObject(pHunter):engageCombat(pRat)
	creo:sendSystemMessage("lw-hunt spawned hunter=" .. CreatureObject(pHunter):getHAM(0) .. " rat=" .. CreatureObject(pRat):getHAM(0))
	createEvent(3000, "LivingWorldDirector", "huntPoll", pPlayer, "1")
end

function LivingWorldDirector:combatXp(pPlayer)
	local pGhost = CreatureObject(pPlayer):getPlayerObject()

	if (pGhost == nil) then
		return 0
	end

	return PlayerObject(pGhost):getExperience("combat_general")
end

function LivingWorldDirector:huntState(key)
	local p = getSceneObject(readData("lw:hunt:" .. key))

	if (p == nil) then
		return "gone", true
	end

	local c = CreatureObject(p)

	if (c:isDead()) then
		return "dead", true
	end

	return c:getHAM(0) .. (c:isInCombat() and "+fight" or ""), false
end

function LivingWorldDirector:huntPoll(pPlayer, args)
	if (pPlayer == nil) then
		return
	end

	local n = tonumber(args) or 1
	local creo = CreatureObject(pPlayer)
	local hunter, hunterDown = self:huntState("hunter")
	local rat, ratDown = self:huntState("rat")
	creo:sendSystemMessage("lw-hunt poll=" .. n .. " hunter=" .. hunter .. " rat=" .. rat)
	self:log("hunt spike poll " .. n .. ": hunter " .. hunter .. ", rat " .. rat, true)

	if (hunterDown or ratDown or n >= 30) then
		local xp = self:combatXp(pPlayer) - readData("lw:hunt:startXp")
		local result = ratDown and "rat_down" or (hunterDown and "hunter_down" or "timeout")
		creo:sendSystemMessage("lw-hunt done result=" .. result .. " polls=" .. n .. " hunter=" .. hunter .. " rat=" .. rat .. " playerXp=" .. xp ..
			" playerInCombat=" .. (creo:isInCombat() and "yes" or "no"))
		self:log("hunt spike: " .. result .. " after " .. n .. " polls, player xp +" .. xp, true)
		createEvent(15000, "LivingWorldDirector", "huntClear", pPlayer, "")
		return
	end

	createEvent(3000, "LivingWorldDirector", "huntPoll", pPlayer, tostring(n + 1))
end

function LivingWorldDirector:huntClear(pPlayer)
	for _, key in ipairs({ "hunter", "rat" }) do
		local p = getSceneObject(readData("lw:hunt:" .. key))

		if (p ~= nil) then
			SceneObject(p):destroyObjectFromWorld()
		end

		deleteData("lw:hunt:" .. key)
	end
end

function LivingWorldDirector:spawn(p)
	local venue = self:venues()[p.venue]
	local spot = venue.spots[p.spot]
	local res = p.res
	local pNpc = spawnMobile(self:planet(), "lw_res_" .. res.id, 0, spot.x, spot.z, spot.y, spot.heading, spot.cell)

	if (pNpc == nil) then
		self:log("spawn failed: " .. res.id .. " (lw_res_" .. res.id .. ")", true)
		return
	end

	local oid = SceneObject(pNpc):getObjectID()
	SceneObject(pNpc):setCustomObjectName(res.name)
	writeData("lw:live:" .. res.id, oid)
	writeStringData("lw:rid:" .. oid, res.id)
	writeStringData("lw:at:" .. res.id, p.venue .. ":" .. p.spot)
	writeStringData("lw:act:" .. res.id, p.activity)

	createEvent(1500 + getRandomNumber(0, 1500), "LivingWorldDirector", "startActivity", pNpc, "")
	self:log("spawned " .. res.id .. " " .. res.name .. " at " .. p.venue .. " spot " .. p.spot .. " (" .. p.activity .. ")")
end

function LivingWorldDirector:spawnLater(pNil, rid)
	if (readData("lw:pending:" .. rid) ~= 1) then
		return
	end

	deleteData("lw:pending:" .. rid)

	if (self:isPaused() or self:liveNpc(rid) ~= nil) then
		return
	end

	local want = readStringData("lw:want:" .. rid)

	if (want == nil or want == "") then
		return
	end

	local venue, spot, activity = string.match(want, "^([^:]+):(%d+):(.+)$")

	if (venue == nil or not self:isAwake(venue, os.time())) then
		return
	end

	self:spawn({ res = self:resident(rid), venue = venue, spot = tonumber(spot), activity = activity })
end

function LivingWorldDirector:startActivity(pNpc)
	if (pNpc == nil) then
		return
	end

	local rid = readStringData("lw:rid:" .. SceneObject(pNpc):getObjectID())

	if (rid == nil or rid == "") then
		return
	end

	local activity = readStringData("lw:act:" .. rid)
	local at = readStringData("lw:at:" .. rid)
	local venue, spot = string.match(at or "", "^([^:]+):(%d+)$")
	local spotData = venue and self:venues()[venue] and self:venues()[venue].spots[tonumber(spot)] or nil
	local creo = CreatureObject(pNpc)

	if (activity == "dance" or activity == "afk") then
		if (not creo:isDancing()) then
			local dance = self:pick(LivingWorldConfig.dances, rid .. ":dance")

			if (not creo:startDance(dance)) then
				creo:startDance("popular")
			end
		end
	elseif (activity == "music") then
		if (not creo:isPlayingMusic()) then
			local song = self:pick(LivingWorldConfig.songs, rid .. ":song")
			local instrument = self:pick(LivingWorldConfig.instruments, rid .. ":instrument")

			if (not creo:startMusic(song, instrument)) then
				creo:startMusic("starwars1", "slitherhorn")
			end
		end
	elseif (spotData ~= nil and spotData.mood ~= "" and creo:getMoodString() ~= spotData.mood) then
		creo:setMoodString(spotData.mood)
	end
end

-- Venues waking -------------------------------------------------------------------------------------

function LivingWorldDirector:spawnAreas()
	for name, venue in pairs(self:venues()) do
		local pCell = getSceneObject(venue.cell)
		local pBuilding = pCell ~= nil and SceneObject(pCell):getParent() or nil

		if (pBuilding == nil) then
			self:log("venue " .. name .. ": cell " .. venue.cell .. " not found", true)
		else
			local x = SceneObject(pBuilding):getWorldPositionX()
			local z = SceneObject(pBuilding):getWorldPositionZ()
			local y = SceneObject(pBuilding):getWorldPositionY()
			local pArea = spawnActiveArea(self:planet(), "object/active_area.iff", x, z, y, venue.radius, 0)

			if (pArea ~= nil) then
				local areaID = SceneObject(pArea):getObjectID()
				createObserver(ENTEREDAREA, "LivingWorldDirector", "onEnter", pArea)
				createObserver(EXITEDAREA, "LivingWorldDirector", "onExit", pArea)
				writeStringData("lw:area:" .. areaID, name)
				writeData("lw:areaOid:" .. name, areaID)
				self:log(string.format("venue %s: area %d on building %d at %.1f %.1f, radius %d", name, areaID,
					SceneObject(pBuilding):getObjectID(), x, y, venue.radius), true)
			end
		end
	end
end

function LivingWorldDirector:members(venue)
	local out = {}
	local list = readStringData("lw:members:" .. venue)

	for oid in string.gmatch(list or "", "%d+") do
		table.insert(out, tonumber(oid))
	end

	return out
end

function LivingWorldDirector:setMembers(venue, list)
	local parts = {}

	for _, oid in ipairs(list) do
		table.insert(parts, tostring(oid))
	end

	writeStringData("lw:members:" .. venue, table.concat(parts, ","))
end

-- Drop members that logged out or left without an exit event
function LivingWorldDirector:refreshMembers(t)
	for name, venue in pairs(self:venues()) do
		local keep = {}
		local pArea = getSceneObject(readData("lw:areaOid:" .. name))

		for _, oid in ipairs(self:members(name)) do
			local pPlayer = getSceneObject(oid)

			if (pPlayer ~= nil and pArea ~= nil and SceneObject(pPlayer):getZoneName() == self:planet()
				and SceneObject(pPlayer):getDistanceTo(pArea) <= venue.radius + 5) then
				table.insert(keep, oid)
			end
		end

		if (#keep > 0) then
			writeData("lw:awakeUntil:" .. name, t + LivingWorldConfig.wakeGraceSeconds)
		end

		self:setMembers(name, keep)
	end
end

function LivingWorldDirector:isAwake(venue, t)
	return #self:members(venue) > 0 or readData("lw:awakeUntil:" .. venue) > t
end

function LivingWorldDirector:onEnter(pArea, pObject)
	if (pObject == nil or not SceneObject(pObject):isPlayerCreature()) then
		return 0
	end

	local venue = readStringData("lw:area:" .. SceneObject(pArea):getObjectID())

	if (venue == nil or venue == "") then
		return 0
	end

	local oid = SceneObject(pObject):getObjectID()
	local list = self:members(venue)
	local known = false

	for _, m in ipairs(list) do
		if (m == oid) then
			known = true
		end
	end

	if (not known) then
		table.insert(list, oid)
		self:setMembers(venue, list)
	end

	writeData("lw:awakeUntil:" .. venue, os.time() + LivingWorldConfig.wakeGraceSeconds)

	if (readData("lw:chatobs:" .. oid) ~= 1) then
		createObserver(SPATIALCHATSENT, "LivingWorldDirector", "onChat", pObject)
		writeData("lw:chatobs:" .. oid, 1)
	end

	self:log("enter " .. venue .. ": " .. CreatureObject(pObject):getFirstName())
	self:update(false)
	createEvent(4000 + getRandomNumber(0, 2000), "LivingWorldDirector", "greet", pObject, venue)
	return 0
end

function LivingWorldDirector:onExit(pArea, pObject)
	if (pObject == nil or not SceneObject(pObject):isPlayerCreature()) then
		return 0
	end

	local venue = readStringData("lw:area:" .. SceneObject(pArea):getObjectID())

	if (venue == nil or venue == "") then
		return 0
	end

	local oid = SceneObject(pObject):getObjectID()
	local keep = {}

	for _, m in ipairs(self:members(venue)) do
		if (m ~= oid) then
			table.insert(keep, m)
		end
	end

	self:setMembers(venue, keep)
	writeData("lw:awakeUntil:" .. venue, os.time() + LivingWorldConfig.wakeGraceSeconds)
	self:log("exit " .. venue .. ": " .. CreatureObject(pObject):getFirstName())
	return 0
end

-- Tick --------------------------------------------------------------------------------------------

function LivingWorldDirector:start()
	if (not LivingWorldConfig.enabled or not isZoneEnabled(self:planet())) then
		return
	end

	-- after /reloadscreenplays: remove whatever the last run left
	self:cleanup()
	deleteData("lw:paused")
	self:spawnAreas()
	createEvent(LivingWorldConfig.tickSeconds * 1000, "LivingWorldDirector", "tick", nil, "")
	self:log("director started: " .. #self:roster().residents .. " residents in " .. self.city, true)
end

function LivingWorldDirector:tick()
	local t0 = getTimestampMilli()
	self:update(true)
	local ms = getTimestampMilli() - t0
	writeData("lw:lastTickMs", ms)
	self:log("tick live=" .. self:liveCount() .. " ms=" .. ms)
	createEvent(LivingWorldConfig.tickSeconds * 1000, "LivingWorldDirector", "tick", nil, "")
end

-- A live resident stays put when the new shift keeps it in the same venue doing the same thing, even if the plan
-- moved it to another spot of that kind (respawning across the room looks like popping). Its old spot may then
-- overlap a newcomer's; accepted for layer 1.
function LivingWorldDirector:canStay(rid, p)
	local at = readStringData("lw:at:" .. rid)

	if (at == p.venue .. ":" .. p.spot) then
		return true
	end

	local venue = string.match(at or "", "^([^:]+):")
	return venue == p.venue and readStringData("lw:act:" .. rid) == p.activity
end

-- Despawn every resident and clear its state (live object, pending spawn, spot, activity). Memories of players
-- (screenplay data on the player) and venue membership are kept. Returns how many were live.
function LivingWorldDirector:cleanup()
	local n = 0

	for _, res in ipairs(self:roster().residents) do
		if (self:liveNpc(res.id) ~= nil) then
			n = n + 1
		end

		self:despawn(res.id)
		deleteData("lw:pending:" .. res.id)
		deleteStringData("lw:want:" .. res.id)
	end

	return n
end

function LivingWorldDirector:isPaused()
	return readData("lw:paused") == 1
end

-- Bring the live residents in line with the plan; with chat, also run idle chatter
function LivingWorldDirector:update(withChat)
	if (self:isPaused()) then
		return
	end

	local t = os.time()
	local clockT = self:clock()
	self:refreshMembers(t)

	local plan = self:plan(clockT)
	local want = {}

	for _, p in ipairs(plan) do
		if (p.venue ~= nil and self:isAwake(p.venue, t)) then
			want[p.res.id] = p
		end
	end

	local live = 0

	for _, res in ipairs(self:roster().residents) do
		local oid = readData("lw:live:" .. res.id)

		if (oid ~= nil and oid ~= 0) then
			local p = want[res.id]
			local pNpc = getSceneObject(oid)

			if (pNpc == nil) then
				self:forget(res.id)
			elseif (p == nil or not self:canStay(res.id, p)) then
				self:despawn(res.id)
			else
				live = live + 1
				self:startActivity(pNpc)
			end
		end
	end

	local delay = 300

	for _, p in ipairs(plan) do
		local rid = p.res.id

		if (want[rid] ~= nil and self:liveNpc(rid) == nil and readData("lw:pending:" .. rid) ~= 1 and live < LivingWorldConfig.maxLive) then
			writeStringData("lw:want:" .. rid, p.venue .. ":" .. p.spot .. ":" .. p.activity)
			writeData("lw:pending:" .. rid, 1)
			createEvent(delay, "LivingWorldDirector", "spawnLater", nil, rid)
			delay = delay + getRandomNumber(500, 2000)
			live = live + 1
		end
	end

	if (withChat) then
		for name, _ in pairs(self:venues()) do
			if (#self:members(name) > 0) then
				self:idleChat(name, t)
			end
		end
	end
end

-- Chat ---------------------------------------------------------------------------------------------

function LivingWorldDirector:line(intent, style, values)
	local lines = LivingWorldChat.lines(intent, style)

	if (lines == nil) then
		return nil
	end

	local now = os.time()

	for _ = 1, 5, 1 do
		local text = lines[getRandomNumber(1, #lines)]
		local key = "lw:said:" .. LivingWorldSchedule.hash(text)

		if (readData(key) < now - 3600 or #lines == 1) then
			writeData(key, now)
			return LivingWorldChat.fill(text, values or {})
		end
	end

	return LivingWorldChat.fill(lines[getRandomNumber(1, #lines)], values or {})
end

function LivingWorldDirector:say(pNpc, res, intent, values)
	values = values or {}
	values.city = values.city or "Mos Eisley"
	values.name = res.name
	local text = self:line(intent, res.style, values)

	if (text == nil or pNpc == nil) then
		return
	end

	spatialChat(pNpc, text)
	writeData("lw:prevTalk", readData("lw:lastTalk"))
	writeData("lw:lastTalk", os.time())
end

function LivingWorldDirector:talkers(venue)
	local out = {}

	for _, live in ipairs(self:liveIn(venue)) do
		if (readStringData("lw:act:" .. live.res.id) ~= "afk") then
			table.insert(out, live)
		end
	end

	return out
end

-- Progression (spec 4.3) ---------------------------------------------------------------------------

LivingWorldDirector.professions = {
	dancer = { "dancer" }, musician = { "musician" }, barfly = { "image designer", "entertainer" },
	crafter = { "weaponsmith", "armorsmith", "architect", "chef", "tailor", "droid engineer" },
	hunter = { "marksman", "rifleman", "brawler", "scout", "carbineer", "ranger" },
	traveller = { "scout", "pistoleer", "smuggler" }, medic = { "doctor", "combat medic" },
	afk = { "entertainer", "politician" },
}

function LivingWorldDirector:level(res, t)
	return LivingWorldSchedule.level(self:roster(), res, t)
end

function LivingWorldDirector:profession(res)
	return self:pick(self.professions[res.archetype] or { "artisan" }, res.id .. ":prof") or "artisan"
end

-- Returns true if a resident bragged. Milestones: every 10 levels, and master at the cap.
function LivingWorldDirector:brag(talkers)
	local t = self:clock()

	for _, live in ipairs(talkers) do
		local res = live.res
		local now, before = self:level(res, t), self:level(res, t - 86400)
		local step = math.floor(now / 10)

		if (step > math.floor(before / 10) or (now >= LivingWorldSchedule.LEVEL_CAP and before < LivingWorldSchedule.LEVEL_CAP)) then
			if (readData("lw:bragged:" .. res.id) < now) then
				writeData("lw:bragged:" .. res.id, now)
				local intent = (now >= LivingWorldSchedule.LEVEL_CAP) and "brag_master" or "brag_progress"
				self:say(live.npc, res, intent, { prof = self:profession(res), level = tostring(now) })
				self:log("brag " .. res.id .. " level " .. now .. " (" .. intent .. ")")

				for _, other in ipairs(talkers) do
					if (other.res.id ~= res.id and getRandomNumber(1, 3) > 1) then
						createEvent(3000 + getRandomNumber(0, 3000), "LivingWorldDirector", "replyLater", other.npc,
							"grats|" .. string.match(res.name, "^(%S+)"))
						break
					end
				end

				return true
			end
		end
	end

	return false
end

function LivingWorldDirector:idleChat(venue, t)
	if (LivingWorldConfig.chatRate <= 0) then
		return
	end

	-- never more than two lines in ten seconds
	if (readData("lw:prevTalk") > t - 10) then
		return
	end

	-- a resident who passed a milestone in the last day says so once (no chance roll: it's rare), and someone may
	-- congratulate them
	if (self:brag(self:talkers(venue))) then
		return
	end

	local chance = math.min(100, math.floor(40 * LivingWorldConfig.chatRate))

	if (getRandomNumber(1, 100) > chance) then
		return
	end

	local talkers = self:talkers(venue)

	if (#talkers == 0) then
		return
	end

	local who = talkers[getRandomNumber(1, #talkers)]
	local intent = self:venues()[venue].idle

	if (who.res.archetype == "crafter" and getRandomNumber(1, 2) == 1) then
		intent = "wts_call"
	elseif (venue == "cantina" and who.res.archetype ~= "dancer" and getRandomNumber(1, 7) == 1) then
		intent = "lf_buff"
	end

	self:say(who.npc, who.res, intent)
end

-- Memory: "met:<id>" times met (once a day), "last:<id>" last day met (YYYYMMDD), "greet:<id>" day last greeted
function LivingWorldDirector:memory(pPlayer, key)
	return readScreenPlayData(pPlayer, "LivingWorld", key)
end

function LivingWorldDirector:remember(pPlayer, rid, today)
	if (not LivingWorldConfig.memory) then
		return
	end

	if (self:memory(pPlayer, "last:" .. rid) ~= today) then
		local met = tonumber(self:memory(pPlayer, "met:" .. rid)) or 0
		writeScreenPlayData(pPlayer, "LivingWorld", "met:" .. rid, tostring(met + 1))
		writeScreenPlayData(pPlayer, "LivingWorld", "last:" .. rid, today)
	end
end

function LivingWorldDirector:daysBetween(fromKey, toKey)
	local function toTime(key)
		return os.time({ year = tonumber(string.sub(key, 1, 4)), month = tonumber(string.sub(key, 5, 6)),
			day = tonumber(string.sub(key, 7, 8)), hour = 12 })
	end

	if (fromKey == nil or fromKey == "" or toKey == nil or toKey == "") then
		return 0
	end

	return math.floor((toTime(toKey) - toTime(fromKey)) / 86400 + 0.5)
end

function LivingWorldDirector:greet(pPlayer, args)
	-- args: "<venue>" or "<venue>:<try>"; residents are still arriving just after you walk in, so try a few times
	local venue, try = string.match(args or "", "^([^:]+):?(%d*)$")
	try = tonumber(try) or 1

	if (pPlayer == nil or venue == nil or venue == "") then
		return
	end

	local poid = SceneObject(pPlayer):getObjectID()
	local now = os.time()

	if (readData("lw:greetAt:" .. poid) > now - 60) then
		return
	end

	local today = LivingWorldSchedule.dayKey(self:clock())
	local best, bestKnown = nil, false

	for _, live in ipairs(self:talkers(venue)) do
		if (self:memory(pPlayer, "greet:" .. live.res.id) ~= today) then
			local known = LivingWorldConfig.memory and (tonumber(self:memory(pPlayer, "met:" .. live.res.id)) or 0) > 0

			if (best == nil or (known and not bestKnown) or (known == bestKnown and getRandomNumber(1, 3) == 1)) then
				best, bestKnown = live, known
			end
		end
	end

	if (best == nil) then
		if (try < 3) then
			createEvent(4000, "LivingWorldDirector", "greet", pPlayer, venue .. ":" .. (try + 1))
		end

		return
	end

	local intent = "greet_new"

	if (bestKnown) then
		intent = self:daysBetween(self:memory(pPlayer, "last:" .. best.res.id), today) >= 14 and "greet_long" or "greet_known"
	end

	self:say(best.npc, best.res, intent, { player = CreatureObject(pPlayer):getFirstName() })
	writeData("lw:greetAt:" .. poid, now)
	writeScreenPlayData(pPlayer, "LivingWorld", "greet:" .. best.res.id, today)
	self:remember(pPlayer, best.res.id, today)
	self:log("greet " .. CreatureObject(pPlayer):getFirstName() .. ": " .. best.res.id .. " " .. intent)
end

local function lwHasWord(text, words)
	for _, w in ipairs(words) do
		if (string.find(" " .. text .. " ", "[^%w]" .. w .. "[^%w]") ~= nil) then
			return true
		end
	end

	return false
end

function LivingWorldDirector:intentOf(text)
	if (lwHasWord(text, { "bot", "bots", "droid", "npc", "ai" }) and lwHasWord(text, { "you", "u", "are", "r", "ur" })) then
		return "reply_bot"
	elseif (lwHasWord(text, { "ty", "thx", "thanks", "thank", "tyvm" })) then
		return "reply_thanks"
	elseif (lwHasWord(text, { "hi", "hello", "hey", "yo", "sup", "hiya", "heya", "greetings", "evening" }) or string.find(text, "o/", 1, true)) then
		return "reply_hi"
	elseif (lwHasWord(text, { "wts", "selling", "sale" })) then
		return "reply_selling"
	elseif (lwHasWord(text, { "lf", "lfg", "anyone", "need" })) then
		return "reply_lf"
	elseif (string.find(text, "?", 1, true)) then
		return "reply_question"
	end

	return "reply_unknown"
end

function LivingWorldDirector:onChat(pPlayer, pChatMessage)
	if (pPlayer == nil or pChatMessage == nil) then
		return 0
	end

	local msg = getChatMessage(pChatMessage)

	if (msg == nil or msg == "") then
		return 0
	end

	local lower = string.lower(msg)

	if (string.sub(lower, 1, 3) == "lw ") then
		self:command(pPlayer, lower)
		return 0
	end

	if (not LivingWorldConfig.replies) then
		return 0
	end

	local poid = SceneObject(pPlayer):getObjectID()
	local venue = nil

	for name, _ in pairs(self:venues()) do
		for _, m in ipairs(self:members(name)) do
			if (m == poid) then
				venue = name
			end
		end
	end

	if (venue == nil) then
		return 0
	end

	local intent = self:intentOf(lower)
	local near, named = {}, nil

	for _, live in ipairs(self:talkers(venue)) do
		if (SceneObject(live.npc):getDistanceTo(pPlayer) <= LivingWorldConfig.replyRange) then
			table.insert(near, live)
			local first = string.lower(string.match(live.res.name, "^(%S+)") or "")

			if (first ~= "" and string.find(lower, first, 1, true)) then
				named = live
			end
		end
	end

	-- a hello to the room can be answered from across the room (spatial chat carries further than replyRange);
	-- otherwise a quiet hour with nobody near the door means a player's "hi" goes unanswered
	if (#near == 0 and intent == "reply_hi") then
		near = self:talkers(venue)
	end

	if (#near == 0) then
		-- afk residents never talk, so a venue of only afk residents stays quiet
		local why = (#self:talkers(venue) == 0) and "nobody here can talk (all afk)" or ("nobody within " .. LivingWorldConfig.replyRange .. " m")
		self:log("chat from " .. CreatureObject(pPlayer):getFirstName() .. " in " .. venue .. ": " .. intent .. ", " .. why)
		return 0
	end

	-- small talk nobody was asked about only gets an answer now and then
	if (intent == "reply_unknown" and named == nil and getRandomNumber(1, 10) > 3) then
		return 0
	end

	local first = named or near[getRandomNumber(1, #near)]
	local args = intent .. "|" .. CreatureObject(pPlayer):getFirstName()
	self:log("chat from " .. CreatureObject(pPlayer):getFirstName() .. " in " .. venue .. ": " .. intent .. ", " .. #near .. " near, " .. first.res.id .. " answers")
	createEvent(1500 + getRandomNumber(0, 2500), "LivingWorldDirector", "replyLater", first.npc, args)
	self:remember(pPlayer, first.res.id, LivingWorldSchedule.dayKey(self:clock()))

	if (intent == "reply_hi" and #near > 1 and getRandomNumber(1, 4) == 1) then
		local second = near[getRandomNumber(1, #near)]

		if (second.res.id ~= first.res.id) then
			createEvent(4000 + getRandomNumber(0, 2500), "LivingWorldDirector", "replyLater", second.npc, args)
		end
	end

	return 0
end

function LivingWorldDirector:replyLater(pNpc, args)
	if (pNpc == nil) then
		return
	end

	local intent, player = string.match(args or "", "^([^|]+)|(.*)$")
	local rid = readStringData("lw:rid:" .. SceneObject(pNpc):getObjectID())
	local res = rid ~= nil and rid ~= "" and self:resident(rid) or nil

	if (intent == nil or res == nil) then
		self:log("reply dropped: args " .. tostring(args) .. ", rid " .. tostring(rid))
		return
	end

	self:log("reply " .. res.id .. ": " .. intent)
	self:say(pNpc, res, intent, { player = player })
end

-- Test commands ---------------------------------------------------------------------------------------

function LivingWorldDirector:command(pPlayer, lower)
	local words = {}

	for w in string.gmatch(lower, "%S+") do
		table.insert(words, w)
	end

	local cmd = words[2] or ""
	local creo = CreatureObject(pPlayer)

	if (cmd == "who") then
		-- "lw who <unix time>" plans for that moment instead of now (DevKit `swg living verify` compares it with Python)
		local t = tonumber(words[3] or "") or self:clock()
		local plan = self:plan(t)
		local placed = 0

		for _, p in ipairs(plan) do
			if (p.venue ~= nil) then
				placed = placed + 1
			end
		end

		creo:sendSystemMessage("lw-who " .. os.date("%Y-%m-%dT%H:%M", t) .. " shift=" .. LivingWorldSchedule.shiftIndex(t) ..
			" online=" .. #plan .. " placed=" .. placed .. " sum=" .. LivingWorldSchedule.checksum(plan))
	elseif (cmd == "report") then
		local t = os.time()
		local awake = {}

		for name, _ in pairs(self:venues()) do
			if (self:isAwake(name, t)) then
				table.insert(awake, name .. "(" .. #self:members(name) .. " in, " .. #self:liveIn(name) .. " live, " .. #self:talkers(name) .. " talk)")
			end
		end

		table.sort(awake)
		creo:sendSystemMessage("lw-report live=" .. self:liveCount() .. " awake=" .. table.concat(awake, ",") ..
			" lastTickMs=" .. readData("lw:lastTickMs") .. " paused=" .. (self:isPaused() and "yes" or "no"))
	elseif (cmd == "tick") then
		self:update(false)
		creo:sendSystemMessage("lw-tick live=" .. self:liveCount())
	elseif (cmd == "memory") then
		local known = {}

		for _, res in ipairs(self:roster().residents) do
			local met = self:memory(pPlayer, "met:" .. res.id)

			if (met ~= nil and met ~= "") then
				table.insert(known, res.id .. "=" .. met)
			end
		end

		creo:sendSystemMessage("lw-memory " .. table.concat(known, ","))
	elseif (cmd == "why") then
		creo:sendSystemMessage("lw-why " .. self:why(words[3] or ""))
	elseif (cmd == "levels") then
		local t = tonumber(words[3] or "") or self:clock()
		local total, masters = 0, 0

		for _, res in ipairs(self:roster().residents) do
			local lv = self:level(res, t)
			total = total + lv

			if (lv >= LivingWorldSchedule.LEVEL_CAP) then
				masters = masters + 1
			end
		end

		creo:sendSystemMessage("lw-levels t=" .. t .. " sum=" .. total .. " masters=" .. masters)
	elseif (cmd == "pause" or cmd == "resume" or cmd == "cleanup" or cmd == "forget" or cmd == "hunt" or cmd == "clock") then
		local pGhost = creo:getPlayerObject()

		if (pGhost == nil or not PlayerObject(pGhost):isPrivileged()) then
			creo:sendSystemMessage("lw-" .. cmd .. " refused: GMs only")
			return
		end

		if (cmd == "clock") then
			-- lw clock at HH:MM [+Nd]  (schedule clock reads HH:MM today or N days ahead, for 15 min) | reset | (show)
			if (words[3] == "at" and words[4] ~= nil) then
				local hh, mm = string.match(words[4], "^(%d%d?):(%d%d)$")

				if (hh == nil or tonumber(hh) > 23 or tonumber(mm) > 59) then
					creo:sendSystemMessage("lw-clock refused: use lw clock at HH:MM")
					return
				end

				writeData("lw:clockUntil", 0)
				local base = LivingWorldSchedule.now(LivingWorldConfig.clockOffsetHours)
				local d = os.date("*t", base)
				local plusDays = tonumber(string.match(words[5] or "", "^%+(%d+)d$") or "0")
				local target = os.time({ year = d.year, month = d.month, day = d.day + plusDays, hour = tonumber(hh), min = tonumber(mm), sec = 0 })
				writeData("lw:clockShift", target - base)
				writeData("lw:clockUntil", os.time() + self.clockShiftSeconds)
			elseif (words[3] == "reset") then
				writeData("lw:clockUntil", 0)
				writeData("lw:clockShift", 0)
			end

			local shift = self:clockShift()
			creo:sendSystemMessage("lw-clock now=" .. os.date("%Y-%m-%dT%H:%M", self:clock()) .. " shift=" .. shift ..
				(shift ~= 0 and (" until=" .. os.date("%H:%M", readData("lw:clockUntil"))) or ""))
		elseif (cmd == "hunt") then
			-- phase C spike: a hunter and a womp rat spawn next to wherever you stand 6 s from now (step outside first)
			createEvent(6000, "LivingWorldDirector", "huntStart", pPlayer, "")
			creo:sendSystemMessage("lw-hunt armed: spawning beside you in 6 s")
		elseif (cmd == "pause") then
			writeData("lw:paused", 1)
			local n = self:cleanup()
			self:log("paused by " .. creo:getFirstName() .. ", " .. n .. " despawned", true)
			creo:sendSystemMessage("lw-pause despawned=" .. n .. " live=" .. self:liveCount())
		elseif (cmd == "resume") then
			deleteData("lw:paused")
			self:update(false)
			self:log("resumed by " .. creo:getFirstName(), true)
			creo:sendSystemMessage("lw-resume live=" .. self:liveCount() .. " (more arrive over a few seconds)")
		elseif (cmd == "forget") then
			local n = 0

			for _, res in ipairs(self:roster().residents) do
				local v = self:memory(pPlayer, "greet:" .. res.id)

				if (v ~= nil and v ~= "") then
					deleteScreenPlayData(pPlayer, "LivingWorld", "greet:" .. res.id)
					n = n + 1
				end

				deleteData("lw:bragged:" .. res.id) -- milestones may be announced again
			end

			deleteData("lw:greetAt:" .. SceneObject(pPlayer):getObjectID())
			creo:sendSystemMessage("lw-forget greetings=" .. n)
		else
			local n = self:cleanup()
			self:log("cleanup by " .. creo:getFirstName() .. ", " .. n .. " despawned", true)
			creo:sendSystemMessage("lw-cleanup despawned=" .. n .. " live=" .. self:liveCount() .. " (the next tick brings residents back)")
		end
	end
end

-- One line on why a resident is where it is: schedule, plan, venue state and live object
function LivingWorldDirector:why(rid)
	local res = self:resident(rid)

	if (res == nil) then
		return rid .. ": no such resident (ids look like mo07; see lw who or swg living who)"
	end

	local out = rid .. " " .. res.name .. " (" .. res.archetype .. ", " .. res.schedule .. ", level " ..
		self:level(res, self:clock()) .. " " .. self:profession(res) .. ")"

	if (self:isPaused()) then
		return out .. ": the director is paused"
	end

	local p = nil

	for _, q in ipairs(self:plan(self:clock())) do
		if (q.res.id == rid) then
			p = q
		end
	end

	local live = self:liveNpc(rid) ~= nil
	local at = readStringData("lw:at:" .. rid)

	if (p == nil) then
		out = out .. ": offline now (its schedule has no session at this time)"
	elseif (p.venue == nil) then
		out = out .. ": online, " .. p.activity .. " elsewhere (no venue spot this shift)"
	elseif (not self:isAwake(p.venue, os.time())) then
		out = out .. ": planned for the " .. p.venue .. " (" .. p.activity .. "), but no player is there, so it is asleep"
	else
		out = out .. ": planned for the " .. p.venue .. " spot " .. p.spot .. " (" .. p.activity .. "), venue awake"
	end

	if (live) then
		out = out .. "; live at " .. tostring(at) .. " doing " .. tostring(readStringData("lw:act:" .. rid))
	elseif (readData("lw:pending:" .. rid) == 1) then
		out = out .. "; spawn pending"
	else
		out = out .. "; not live"
	end

	return out
end
