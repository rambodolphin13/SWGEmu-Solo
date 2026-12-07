-- World Event Runner (GOALS.md goal 8: event editor + data-driven content).
--
-- Runs world events described by plain data files, without a rebuild or restart:
--   scripts/custom_scripts/world_events/defs/<name>.lua   events kept in the checkout
--   world_events/defs/<name>.lua                         copies the DevKit sends to the server (win over the above)
-- An event file is read when the event starts, so new or edited events need no restart.
--
-- The DevKit talks to the runner through files in bin/world_events/:
--   queue.txt    the kit appends one command per line:  <seq>|run|<name>|<planet>|<x>|<y>
--                                                      <seq>|stop|<run id or "all">
--                (planet/x/y may be empty: the event file's own location is used)
--   status.json  the runner writes what is running, recent results and problems (read by `swg event status`)
--
-- State lives in shared memory (writeData/writeStringData): Core3 runs screenplay callbacks in several Lua
-- states, so plain Lua globals are not shared between calls. Everything changes inside the single tick chain.
--
-- Mobiles are spawned without respawn and are not saved, so a restart leaves nothing behind.
-- Messages in the log start with [WorldEvents]; player-facing test lines start with "wev-".

WorldEventRunner = ScreenPlay:new {
	numberOfActs = 1,
	enabled = true,

	tickMs = 2000,
	dir = "world_events/",
	defsInScripts = "scripts/custom_scripts/world_events/defs/",
	maxRuns = 5,           -- events running at once
	maxMobsPerWave = 60,
	maxRecent = 10,
	statusEveryTicks = 5,  -- write status.json at least this often (a heartbeat for the kit)
}

registerScreenPlay("WorldEventRunner", true)

-- Helpers ----------------------------------------------------------------------------------------------

local loadChunk = loadstring or load

function WorldEventRunner:log(msg)
	logLua(LT_LOG, "[WorldEvents] " .. msg)
end

function WorldEventRunner:problem(msg)
	logLua(LT_WARNING, "[WorldEvents] " .. msg)
	local list = self:loadTable("wev:problems") or {}
	table.insert(list, os.date("%H:%M:%S") .. " " .. msg)
	while #list > 10 do
		table.remove(list, 1)
	end
	self:saveTable("wev:problems", list)
end

-- Lua value -> Lua source (plain data only), and back.
local function serialize(v)
	local t = type(v)
	if t == "number" or t == "boolean" then
		return tostring(v)
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "table" then
		local parts = {}
		for k, val in pairs(v) do
			local key
			if type(k) == "number" then
				key = "[" .. k .. "]"
			else
				key = "[" .. string.format("%q", tostring(k)) .. "]"
			end
			table.insert(parts, key .. "=" .. serialize(val))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "nil"
end

function WorldEventRunner:saveTable(key, tbl)
	writeStringData(key, serialize(tbl))
end

function WorldEventRunner:loadTable(key)
	local s = readStringData(key)
	if s == nil or s == "" then
		return nil
	end
	local fn = loadChunk("return " .. s)
	if fn == nil then
		return nil
	end
	local ok, val = pcall(fn)
	if ok then
		return val
	end
	return nil
end

-- Lua value -> JSON (for status.json).
local function json(v)
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return "null"
		end
		return tostring(v)
	elseif t == "boolean" then
		return tostring(v)
	elseif t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c)
			if c == '"' then return '\\"' end
			if c == "\\" then return "\\\\" end
			if c == "\n" then return "\\n" end
			return string.format("\\u%04x", string.byte(c))
		end) .. '"'
	elseif t == "table" then
		local count = 0
		for _ in pairs(v) do
			count = count + 1
		end
		if count == #v then -- empty, or a plain list
			local parts = {}
			for i = 1, #v do
				parts[i] = json(v[i])
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, val in pairs(v) do
			table.insert(parts, json(tostring(k)) .. ":" .. json(val))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end

local function split(line, sep)
	local out = {}
	local from = 1
	while true do
		local i = string.find(line, sep, from, true)
		if i == nil then
			table.insert(out, string.sub(line, from))
			return out
		end
		table.insert(out, string.sub(line, from, i - 1))
		from = i + 1
	end
end

-- Start and tick --------------------------------------------------------------------------------------

function WorldEventRunner:start()
	if not self.enabled then
		return
	end

	-- Commands already in the queue are from before this start: skip them.
	writeStringData("wev:lastSeq", tostring(self:maxQueuedSeq()))
	self:saveTable("wev:active", {})
	self:saveTable("wev:recent", {})
	self:saveTable("wev:problems", {})
	writeData("wev:ticks", 0)

	createEvent(self.tickMs, "WorldEventRunner", "tick", nil, "")
	self:log("runner started")
end

function WorldEventRunner:tick()
	local ok, err = pcall(function() self:tickBody() end)

	if not ok then
		self:problem("tick failed: " .. tostring(err))
	end

	createEvent(self.tickMs, "WorldEventRunner", "tick", nil, "")
end

function WorldEventRunner:tickBody()
	local changed = self:readQueue()

	local active = self:loadTable("wev:active") or {}
	local still = {}

	for i = 1, #active do
		local run = self:loadTable("wev:run:" .. active[i])
		if run ~= nil then
			if self:updateRun(run) then
				changed = true
			end
			if run.state == "running" then
				table.insert(still, run.id)
			end
		end
	end

	if #still ~= #active then
		self:saveTable("wev:active", still)
		changed = true
	end

	local ticks = readData("wev:ticks") + 1
	writeData("wev:ticks", ticks)

	if changed or #still > 0 or ticks % self.statusEveryTicks == 0 then
		self:writeStatus()
	end
end

-- Commands from the kit -----------------------------------------------------------------------------

function WorldEventRunner:maxQueuedSeq()
	local f = io.open(self.dir .. "queue.txt", "r")
	if f == nil then
		return 0
	end
	local maxSeq = 0
	for line in f:lines() do
		local seq = tonumber(split(line, "|")[1])
		if seq ~= nil and seq > maxSeq then
			maxSeq = seq
		end
	end
	f:close()
	return maxSeq
end

function WorldEventRunner:readQueue()
	local f = io.open(self.dir .. "queue.txt", "r")
	if f == nil then
		return false
	end

	local lastSeq = tonumber(readStringData("wev:lastSeq")) or 0
	local newest = lastSeq
	local cmds = {}

	for line in f:lines() do
		local parts = split(line:gsub("[\r\n]", ""), "|")
		local seq = tonumber(parts[1])
		if seq ~= nil and seq > lastSeq then
			table.insert(cmds, parts)
			if seq > newest then
				newest = seq
			end
		end
	end
	f:close()

	if newest == lastSeq then
		return false
	end
	writeStringData("wev:lastSeq", tostring(newest))

	for i = 1, #cmds do
		local c = cmds[i]
		if c[2] == "run" then
			self:startRun(tonumber(c[1]), c[3], c[4], tonumber(c[5]), tonumber(c[6]))
		elseif c[2] == "stop" then
			self:stopRuns(c[3])
		else
			self:problem("unknown command: " .. tostring(c[2]))
		end
	end

	return true
end

-- Event files ----------------------------------------------------------------------------------------

function WorldEventRunner:loadDef(name)
	if name == nil or not string.match(name, "^[%w_]+$") then
		return nil, "bad event name: " .. tostring(name)
	end

	local paths = { self.dir .. "defs/" .. name .. ".lua", self.defsInScripts .. name .. ".lua" }

	for i = 1, #paths do
		local f = io.open(paths[i], "r")
		if f ~= nil then
			local src = f:read("*a")
			f:close()
			local fn, err = loadChunk(src, "=" .. paths[i])
			if fn == nil then
				return nil, "cannot read " .. paths[i] .. ": " .. tostring(err)
			end
			local ok, def = pcall(fn)
			if not ok or type(def) ~= "table" then
				return nil, paths[i] .. " must return a table: " .. tostring(def)
			end
			return def, nil
		end
	end

	return nil, "no event file for " .. name
end

function WorldEventRunner:checkDef(def)
	if type(def.planet) ~= "string" or not isZoneEnabled(def.planet) then
		return "planet " .. tostring(def.planet) .. " is not enabled"
	end
	if type(def.x) ~= "number" or type(def.y) ~= "number" then
		return "x and y must be numbers"
	end
	if type(def.waves) ~= "table" or #def.waves == 0 then
		return "an event needs at least one wave"
	end
	for w = 1, #def.waves do
		local wave = def.waves[w]
		if type(wave.spawns) ~= "table" or #wave.spawns == 0 then
			return "wave " .. w .. " has no spawns"
		end
		local n = 0
		for s = 1, #wave.spawns do
			local sp = wave.spawns[s]
			if type(sp.template) ~= "string" then
				return "wave " .. w .. " spawn " .. s .. " has no template"
			end
			n = n + (sp.count or 1)
		end
		if n > self.maxMobsPerWave then
			return "wave " .. w .. " spawns " .. n .. " (most allowed: " .. self.maxMobsPerWave .. ")"
		end
	end
	return nil
end

-- Runs -----------------------------------------------------------------------------------------------

function WorldEventRunner:startRun(id, name, planet, x, y)
	local active = self:loadTable("wev:active") or {}

	if #active >= self.maxRuns then
		self:problem("not started " .. tostring(name) .. ": " .. self.maxRuns .. " events already running")
		return
	end

	local def, err = self:loadDef(name)

	if def == nil then
		self:problem("not started: " .. err)
		self:remember({ id = id, name = name, state = "failed", message = err, endedAt = os.time() })
		return
	end

	if planet ~= nil and planet ~= "" then
		def.planet = planet
	end
	if x ~= nil and y ~= nil then
		def.x = x
		def.y = y
	end

	err = self:checkDef(def)

	if err ~= nil then
		self:problem("not started " .. name .. ": " .. err)
		self:remember({ id = id, name = name, state = "failed", message = err, endedAt = os.time() })
		return
	end

	def.radius = def.radius or 20
	def.range = def.range or 150
	def.duration = def.duration or 900

	local z = getWorldFloor(def.x, def.y, def.planet)
	local pArea = spawnActiveArea(def.planet, "object/active_area.iff", def.x, z, def.y, def.range, 0)

	if pArea == nil then
		self:problem("not started " .. name .. ": could not place its area")
		self:remember({ id = id, name = name, state = "failed", message = "could not place its area", endedAt = os.time() })
		return
	end

	local now = os.time()
	local run = {
		id = id, name = name, title = def.title or name, def = def,
		state = "running", startedAt = now, endsAt = now + def.duration,
		wave = 0, waveAt = now, clearedAt = now, mobs = {},
		spawned = 0, killed = 0, participants = {}, areaOid = SceneObject(pArea):getObjectID(),
	}

	table.insert(active, id)
	self:saveTable("wev:active", active)
	self:saveRun(run)

	self:log(string.format("started %s (run %s) on %s at %.0f %.0f", name, tostring(id), def.planet, def.x, def.y))
	self:announce(run, def.announce and def.announce.start)
	self:say(run, "wev-start " .. name)
end

function WorldEventRunner:saveRun(run)
	self:saveTable("wev:run:" .. run.id, run)
end

-- Called every tick for a running event. Returns true if something changed.
function WorldEventRunner:updateRun(run)
	if run.state ~= "running" then
		return false
	end

	local def = run.def
	local now = os.time()
	local changed = false

	-- who is taking part
	local pArea = getSceneObject(run.areaOid)
	if pArea ~= nil then
		local players = SceneObject(pArea):getPlayersInRange(def.range)
		if players ~= nil then
			for i = 1, #players do
				local oid = SceneObject(players[i]):getObjectID()
				if run.participants[tostring(oid)] == nil then
					run.participants[tostring(oid)] = CreatureObject(players[i]):getFirstName()
					changed = true
				end
			end
		end
	end

	-- current wave
	local alive = {}
	for i = 1, #run.mobs do
		local p = getSceneObject(run.mobs[i])
		if p ~= nil and not CreatureObject(p):isDead() then
			table.insert(alive, run.mobs[i])
		end
	end
	if #alive ~= #run.mobs then
		run.killed = run.killed + (#run.mobs - #alive)
		run.mobs = alive
		changed = true
		if #alive == 0 then
			run.clearedAt = now
		end
	end

	if now >= run.endsAt then
		self:finishRun(run, "expired")
		return true
	end

	local nextWave = def.waves[run.wave + 1]

	if nextWave ~= nil then
		local delay = nextWave.delay or 0
		local ready
		if run.wave == 0 then
			ready = now - run.startedAt >= delay
		elseif nextWave.after == "time" then
			ready = now - run.waveAt >= delay
		else -- "cleared" (default): the previous wave is all dead
			ready = #run.mobs == 0 and now - run.clearedAt >= delay
		end
		if ready then
			self:spawnWave(run, run.wave + 1)
			changed = true
		end
	elseif #run.mobs == 0 then
		self:finishRun(run, "done")
		return true
	end

	if changed then
		self:saveRun(run)
	end
	return changed
end

function WorldEventRunner:spawnWave(run, w)
	local def = run.def
	local wave = def.waves[w]

	run.wave = w
	run.waveAt = os.time()

	for s = 1, #wave.spawns do
		local sp = wave.spawns[s]
		for n = 1, (sp.count or 1) do
			local x, y
			if sp.dx ~= nil and sp.dy ~= nil then
				x = def.x + sp.dx
				y = def.y + sp.dy
			else
				local r = sp.radius or def.radius
				local a = getRandomNumber(0, 359) * math.pi / 180
				local d = getRandomNumber(0, math.max(1, math.floor(r)))
				x = def.x + math.cos(a) * d
				y = def.y + math.sin(a) * d
			end
			local z = getWorldFloor(x, y, def.planet)
			local pMob = spawnMobile(def.planet, sp.template, 0, x, z, y, getRandomNumber(0, 359), 0)
			if pMob == nil then
				self:problem(run.name .. " wave " .. w .. ": could not spawn " .. sp.template)
			else
				if sp.name ~= nil and sp.name ~= "" then
					SceneObject(pMob):setCustomObjectName(sp.name)
				end
				table.insert(run.mobs, SceneObject(pMob):getObjectID())
				run.spawned = run.spawned + 1
			end
		end
	end

	self:log(run.name .. " wave " .. w .. ": " .. #run.mobs .. " spawned")
	self:announce(run, wave.announce)
	self:say(run, "wev-wave " .. run.name .. " " .. w .. " mobs=" .. #run.mobs)
end

function WorldEventRunner:finishRun(run, state)
	run.state = state
	run.endedAt = os.time()

	for i = 1, #run.mobs do
		local p = getSceneObject(run.mobs[i])
		if p ~= nil then
			SceneObject(p):destroyObjectFromWorld()
		end
	end
	run.mobs = {}

	if state == "done" then
		run.rewarded = self:giveRewards(run)
	end

	local a = run.def.announce or {}
	if state == "done" then
		self:announce(run, a.finish)
	elseif state == "expired" then
		self:announce(run, a.expire)
	end
	self:say(run, "wev-end " .. run.name .. " " .. state .. " killed=" .. run.killed)

	local pArea = getSceneObject(run.areaOid)
	if pArea ~= nil then
		SceneObject(pArea):destroyObjectFromWorld()
	end

	self:log(string.format("%s (run %s) ended: %s, %d spawned, %d killed", run.name, tostring(run.id), state, run.spawned, run.killed))
	self:remember({ id = run.id, name = run.name, title = run.title, state = state, spawned = run.spawned,
		killed = run.killed, waves = run.wave, startedAt = run.startedAt, endedAt = run.endedAt,
		participants = run.participants, rewarded = run.rewarded })
	deleteStringData("wev:run:" .. run.id)
end

function WorldEventRunner:stopRuns(which)
	local active = self:loadTable("wev:active") or {}
	local still = {}

	for i = 1, #active do
		if which == "all" or tostring(active[i]) == tostring(which) then
			local run = self:loadTable("wev:run:" .. active[i])
			if run ~= nil then
				self:finishRun(run, "stopped")
			end
		else
			table.insert(still, active[i])
		end
	end

	self:saveTable("wev:active", still)
end

function WorldEventRunner:remember(entry)
	local recent = self:loadTable("wev:recent") or {}
	table.insert(recent, 1, entry)
	while #recent > self.maxRecent do
		table.remove(recent)
	end
	self:saveTable("wev:recent", recent)
end

-- Players --------------------------------------------------------------------------------------------

-- Players in the event's range right now.
function WorldEventRunner:playersNear(run)
	local pArea = getSceneObject(run.areaOid)
	if pArea == nil then
		return {}
	end
	return SceneObject(pArea):getPlayersInRange(run.def.range) or {}
end

function WorldEventRunner:announce(run, text)
	if text == nil or text == "" then
		return
	end
	if run.def.galaxy then
		broadcastToGalaxy(nil, text)
	else
		local players = self:playersNear(run)
		for i = 1, #players do
			CreatureObject(players[i]):sendSystemMessage(text)
		end
	end
end

-- Test lines for DevKit scenarios: only GMs (tester accounts) see them.
function WorldEventRunner:say(run, text)
	local players = self:playersNear(run)
	for i = 1, #players do
		local pGhost = CreatureObject(players[i]):getPlayerObject()
		if pGhost ~= nil and PlayerObject(pGhost):isPrivileged() then
			CreatureObject(players[i]):sendSystemMessage(text)
		end
	end
end

-- Rewards go to everyone who took part and is still online. Returns a summary for the log and status.
function WorldEventRunner:giveRewards(run)
	local rw = run.def.rewards
	if rw == nil then
		return nil
	end

	local given = { players = 0, credits = 0, items = 0 }

	for oid, name in pairs(run.participants) do
		local pPlayer = getSceneObject(tonumber(oid))
		if pPlayer ~= nil and SceneObject(pPlayer):isPlayerCreature() then
			given.players = given.players + 1
			if (rw.credits or 0) > 0 then
				CreatureObject(pPlayer):addCashCredits(rw.credits, true)
				given.credits = given.credits + rw.credits
			end
			local pInventory = CreatureObject(pPlayer):getSlottedObject("inventory")
			if pInventory ~= nil and rw.loot ~= nil then
				for i = 1, #rw.loot do
					local l = rw.loot[i]
					for n = 1, (l.count or 1) do
						if getRandomNumber(1, 100) <= (l.chance or 100) then
							createLoot(pInventory, l.group, l.level or 1, false)
							given.items = given.items + 1
						end
					end
				end
			end
			if rw.message ~= nil and rw.message ~= "" then
				CreatureObject(pPlayer):sendSystemMessage(rw.message)
			end
			if PlayerObject(CreatureObject(pPlayer):getPlayerObject()):isPrivileged() then
				CreatureObject(pPlayer):sendSystemMessage("wev-reward " .. run.name .. " credits=" .. (rw.credits or 0))
			end
		end
	end

	-- goal 16: every credit and item an event creates is logged
	self:log(string.format("rewards %s (run %s): %d players, %d credits, %d items", run.name, tostring(run.id),
		given.players, given.credits, given.items))
	return given
end

-- Status for the kit ---------------------------------------------------------------------------------

function WorldEventRunner:writeStatus()
	local active = self:loadTable("wev:active") or {}
	local runs = {}

	for i = 1, #active do
		local run = self:loadTable("wev:run:" .. active[i])
		if run ~= nil then
			table.insert(runs, { id = run.id, name = run.name, title = run.title, planet = run.def.planet,
				x = run.def.x, y = run.def.y, state = run.state, wave = run.wave, waves = #run.def.waves,
				alive = #run.mobs, spawned = run.spawned, killed = run.killed, startedAt = run.startedAt,
				endsAt = run.endsAt, participants = run.participants })
		end
	end

	local status = {
		heartbeat = os.time(),
		lastSeq = readStringData("wev:lastSeq"),
		active = runs,
		recent = self:loadTable("wev:recent") or {},
		problems = self:loadTable("wev:problems") or {},
	}

	local tmp = self.dir .. "status.json.tmp"
	local f = io.open(tmp, "w")
	if f == nil then
		return
	end
	f:write(json(status))
	f:close()
	if os.rename == nil or not os.rename(tmp, self.dir .. "status.json") then
		local g = io.open(self.dir .. "status.json", "w")
		if g ~= nil then
			g:write(json(status))
			g:close()
		end
	end
end
