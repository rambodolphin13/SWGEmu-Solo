-- From SWGEmu-Solo: lua5.3 docs/jtl/tests/station-jobs.lua
-- Load real conversation and screenplay entry points. Substitute engine objects
-- and drive the same events the game would send, without a running server.
local base = "MMOCoreORB/bin/scripts/"
local now, nextId, objects, data = 60000, 281475001550000, {}, {}
os.time = function() return now end
local function noop() end
local function identity(o) return o end
package.loaded["utils.helpers"], package.loaded["utils.logger"] = {}, {}
Object = {}
function Object:new(o) return setmetatable(o, {__index = self}) end
ScreenPlay, ConvoTemplate, ConvoScreen = Object, Object:new{}, Object:new{}
function ConvoTemplate:addScreen(s) self.screens[s.id] = s end
function ConvoTemplate:getScreen(s) return assert(self.screens[s], s) end
function ConvoScreen:getScreenID() return self.id end
function ConvoScreen:getOptionLink(i) return self.options[i+1][2] end
function ConvoScreen:cloneScreen() return self:new{options = {table.unpack(self.options)}} end
function ConvoScreen:addOption(text, link) table.insert(self.options, {text, link}) end
function ConvoScreen:setCustomDialogText(text) self.text = text end
function ConvoScreen:setStopConversation(v) self.stop = v end
ConvoScreen.setDialogTextTU = noop
local templates = {}
function addConversationTemplate(n, t) templates[n] = t end
function registerScreenPlay(n) assert(_G[n]) end
function includeFile(f)
	if f:match("^conversations/space/spacestation_") then dofile(base .. "mobile/" .. f)
	elseif f:match("^space/spacestations/.*_conv_handler.lua$") or f:match("/StationJobs.lua$") or f:match("/StationTrades.lua$") then
		dofile(base .. "screenplays/" .. f)
	end
end
dofile(base .. "screenplays/conv_handler.lua")
dofile(base .. "mobile/conversations/space/space_conversations.lua")
dofile(base .. "screenplays/space/screenplays.lua")
SpaceStationScreenPlay = {hasCreditsForRepair = function() return true end}
SpaceHelpers = {getPlayerShipFactionHash = function() return 9 end,
	getPlayerShipFactionString = function() return "rebel" end}
LuaConversationTemplate, LuaConversationScreen, LuaConversationSession = identity, identity, identity
CreatureObject, PlayerObject, ShipObject, ShipAiAgent, SceneObject, TangibleObject =
	identity, identity, identity, identity, identity, identity
WAYPOINT_SPACE, ATTACKABLE, DESTROYEDSHIP, LOGGEDOUT = 1, 2, 3, 4
function writeData(k, v) data[k] = v end
function readData(k) return data[k] or 0 end
function deleteData(k) data[k] = nil end
writeStringData, deleteStringData = writeData, deleteData
function readStringData(k) return data[k] or "" end
function writeScreenPlayData(p, n, k, v) p.stats[k] = tostring(v) end
function readScreenPlayData(p, n, k) return p.stats[k] or "" end
function createEvent(ms, n, fn, p, arg)
	if n == "SpaceHelpers" then
		assert(fn == "delayedDestroyShipAgent" and p.leaving)
		objects[p.id] = nil
	else
		assert(fn == "tick" and not p.tick)
		p.tick = arg
	end
end
function cancelEvent(n, fn, p) p.tick = nil end
function createObserver(kind, n, fn, p) assert(not p[kind]) p[kind] = fn end
function dropObserver(kind, n, fn, p) p[kind] = nil end
local function notify(kind,p,other)
	local result = StationJobs[assert(p[kind])](StationJobs,p,other)
	if result == 1 then p[kind] = nil end
	return result
end
local Entity = Object:new{}
local function uid() nextId = nextId + 1 return nextId end
function Entity:getObjectID() return self.id end
function Entity:getPositionX() return self.x end
function Entity:getPositionZ() return self.z end
function Entity:getPositionY() return self.y end
function Entity:move(pt) self.x, self.z, self.y = pt[2], pt[3], pt[4] end
function Entity:getDistanceToPosition3d(x,z,y)
	return math.sqrt((x-self.x)^2 + (z-self.z)^2 + (y-self.y)^2)
end
function Entity:isInRangeWithObject3d(other, r)
	return self.zone == other.zone and self:getDistanceToPosition3d(other.x, other.z, other.y) <= r
end
function Entity:getPlayerObject() return self end
function Entity:getConversationSession() return self end
function Entity:getLastConversationScreen() return self.last end
function Entity:isOnline() return not self.offline end
function Entity:getRootParent() return self.ship end
function Entity:getZoneName() return self.zone end
function Entity:isShipObject() return true end
function Entity:isShipAiAgent() return self.ai end
function Entity:getPilotID() return self.pilot end
function Entity:isShipDestroyed() return self.dead end
function Entity:isShipDisabled() return self.disabled end
function Entity:checkInConversationRange() return not self.far end
function Entity:getFirstName() return "Pilot" end
function Entity:addWaypoint(zone,name,desc,x,z,y,color,active,notify,kind,persists)
	assert(zone:match("^space_") and active and not self.marker and kind == 0 and persists == 0)
	self.marker = {uid(), x, z, y, zone=zone}
	return self.marker[1]
end
function Entity:removeWaypoint(i) assert(self.marker[1] == i) self.marker = nil end
function Entity:addSpaceMissionObject(i) self.marked[i] = true end
function Entity:removeSpaceMissionObject(i) self.marked[i] = nil end
function Entity:addCashCredits(n) self.cash = self.cash + n end
function Entity:getCashCredits() return self.cash end
function Entity:getBankCredits() return self.bank or 0 end
function Entity:sendSystemMessage(s) self.message = s end
function Entity:setCustomObjectName(s) self.name = s end
function Entity:setMissionOwner(p) self.owner = p.id end
function Entity:getMissionOwnerID() return self.owner end
function Entity:setHyperspacing(t) self.leaving = t end
function Entity:assignFixedPatrolPointsTable(points) self.goal = points[1] end
function Entity:engageShipTarget(ship) self.target = ship end
for _, name in ipairs({"setFixedPatrol","setEscort","setEscortSpeed","setShipFactionString","addSpaceFactionAlly",
		"removeSpaceFactionEnemy","setWaveAttack","setPvpStatusBit","addSpaceFactionEnemy",
		"removeSpaceFactionAlly","setDespawnOnNoPlayerInRange"}) do Entity[name] = noop end
function getSceneObject(i) return objects[i] end
local fail
function spawnShipAgent(model, zone, x, z, y, target)
	if fail and model:match(fail) then return nil end
	assert(io.open(base .. "ship_mobile/ships/" .. model .. ".lua")):close()
	local ship = Entity:new{id=uid(), zone=zone, x=x, z=z, y=y, ai=true}
	objects[ship.id] = ship
	return ship
end
local function pilot(station)
	local zone = StationJobs.routes[station].zone
	local p = Entity:new{id=uid(), zone=zone, station=station, stats={}, cash=0, marked={[12]=true}}
	p.ship = Entity:new{id=uid(), zone=zone, pilot=p.id}
	return p
end
local function screen(p, name)
	local t = assert(templates["spacestation_" .. p.station .. "_convotemplate"])
	local h = assert(_G[t.luaClassHandler])
	local s = t:getScreen(name and "station_job_" .. name or t.initialScreen)
	p.last = h:runScreenHandlers(t, p, {}, 0, s)
	return p.last
end
local function option(s, label)
	for i,v in ipairs(s.options) do if v[2] == "station_job_" .. label then return i end end
end
local function start(p, mode)
	local list = screen(p,"list")
	if StationTrades.prices[mode] then
		assert(option(list, "trades"))
		list = screen(p, "trades")
	end
	assert(option(list,mode), mode)
	assert(screen(p,mode).stop and p.tick and p.marker)
end
local function tick(p, seconds)
	local token = assert(p.tick)
	p.tick = nil
	now = now + (seconds or 3)
	StationJobs:tick(p, token)
end
local function arrive(p) p.ship:move(p.marker) tick(p) end
local function role(p, name) return objects[readData(p.id .. ":StationJobs:" .. name)] end
local function clean(p)
	assert(not p[DESTROYEDSHIP] and not p[LOGGEDOUT] and not p.marker and not p.tick, p.message)
	assert(p.marked[12])
	for oid in pairs(p.marked) do assert(oid == 12) end
	for k in pairs(data) do assert(not k:find(tostring(p.id), 1, true), k) end
end
local count = 0
for station, route in pairs(StationJobs.routes) do
	local p = pilot(station)
	local t = assert(templates["spacestation_" .. station .. "_convotemplate"])
	local greeting = screen(p)
	local index = option(greeting, "list")
	assert(index and index == #greeting.options and greeting.options[index-1][2]:find("_repair$"))
	assert(_G[t.luaClassHandler]:getNextConversationScreen(t, p, index-1, {}).id == "station_job_list")
	assert(not option(t:getScreen(t.initialScreen),"list"))
	p.ship.pilot = 0
	assert(not option(screen(p),"list"))
	local file = assert(io.open(base .. "ship_mobile/patrol_points/" .. route.zone .. ".lua"))
	local points = file:read("*a")
	file:close()
	for _, pt in ipairs(route) do
		local x,z,y = points:match('patrolPointName%s*=%s*"' .. pt[1] .. '",%s*x%s*=%s*([%d.-]+),%s*z%s*=%s*([%d.-]+),%s*y%s*=%s*([%d.-]+)')
		assert(tonumber(x) == pt[2] and tonumber(z) == pt[3] and tonumber(y) == pt[4], pt[1])
	end
	count = count + 1
end
assert(count == 10)
print("PASS 10 civilian greetings, existing repair order, pilot gate and 20 registered route points")

local p, q = pilot("corellia"), pilot("corellia")
assert(not option(screen(p,"list"),"elite"))
screen(p,"elite")
assert(not p.tick)
start(p,"local")
local old = p.tick
screen(p,"track")
assert(p.tick == old and p.marker[1] ~= tonumber(old))
start(q,"local")
arrive(p)
arrive(q)
local target, wrong = role(p,"leader"), role(q,"leader")
assert(target.name and target.target == p.ship)
assert(notify(DESTROYEDSHIP,p,wrong) == 0)
assert(notify(DESTROYEDSHIP,p,target) == 1)
clean(p)
assert(q.tick and q.marked[wrong.id])
assert(option(screen(p,"list"),"cash"))
p.ship.far = true
screen(p,"cash")
assert(p.cash == 0)
p.ship.far = false
p.cash, p.bank = 2000000000, 2000000000
screen(p,"cash")
assert(p.stats.due == "1500" and not p.stats.paid)
p.cash, p.bank = 0, 0
screen(p,"cash")
screen(p,"cash")
assert(p.cash == 1350 and p.stats.paid == "1")
screen(q,"confirm")
assert(q.tick)
screen(q,"cancel")
screen(q,"confirm")
clean(q)
assert(not q.stats.due)
assert(not option(screen(p,"list"),"local"))
print("PASS owner-bound credit, status, replot, range, single collection, cooldown and cancellation")

-- DESTROYEDSHIP can run after the temporary ship has left the zone.
-- Keep the last coordinates, including altitude, and reject other sectors.
for _,mode in ipairs({"local", "elite"}) do
	for _,case in ipairs({{"",2500,true}, {"",2501,false}, {"space_lok",1,false}, {"space_corellia",10,true}}) do
		local hunter = pilot("corellia")
		hunter.stats.paid = "2"
		start(hunter,mode)
		arrive(hunter)
		local victim = role(hunter,"leader")
		victim.zone, victim.z = case[1], hunter.ship.z + case[2]
		victim.dead = true
		objects[victim.id] = nil
		assert(notify(DESTROYEDSHIP,hunter,victim) == 1)
		clean(hunter)
		screen(hunter,"cash")
		screen(hunter,"cash")
		assert(hunter.cash == (case[3] and (mode == "local" and 1350 or 3150) or 0))
	end
end
print("PASS both warrant tiers after ship removal, 2500 m inclusive, altitude and sector rejection")

-- The board is independent of the old pilot timer and marker.
now = 60600
start(p,"convoy")
StationJobs:tick(p,old)
assert(p.marker and not role(p,"first"))
arrive(p)
local a,b = role(p,"first"), role(p,"second")
assert(a.goal and a.goal == b.goal and role(p,"raider").target == a)
local pirate = role(p,"raider")
objects[pirate.id] = nil
tick(p)
assert(not p.marked[pirate.id] and p.marked[a.id] and p.marked[b.id] and p.marked[12])
local endPoint = p.marker
p.ship:move(endPoint)
a:move(endPoint)
b:move({0,endPoint[2]+900,endPoint[3],endPoint[4]})
tick(p)
assert(role(p,"reinforcement").target == b and p.tick)
local reinforcement = role(p,"reinforcement")
reinforcement.dead = true
tick(p)
assert(not p.marked[reinforcement.id] and p.marked[a.id] and p.marked[b.id] and p.marked[12])
b:move(endPoint)
tick(p)
clean(p)
screen(p,"cash")
assert(p.cash == 3510 and p.stats.paid == "2")
now = now + 61
start(p,"elite")
arrive(p)
local wing = role(p,"wing")
assert(notify(DESTROYEDSHIP,p,wing) == 0)
wing.dead = true
tick(p)
assert(not p.marked[wing.id] and p.marked[role(p,"leader").id] and p.marked[12])
notify(DESTROYEDSHIP,p,role(p,"leader"))
screen(p,"cash")
assert(p.cash == 6660)
clean(p)
print("PASS two freighters, two pirate waves, veteran unlock, optional wingman and net rewards")

local function convoy()
	now = 61200
	local pilot = pilot("corellia")
	start(pilot,"convoy")
	arrive(pilot)
	return pilot
end
q = convoy()
role(q,"first").dead = true
role(q,"second"):move(q.marker)
q.ship:move(q.marker)
tick(q)
clean(q)
screen(q,"cash")
assert(q.cash == 1080)
q = convoy()
role(q,"first").dead, role(q,"second").disabled = true,true
tick(q)
clean(q)
assert(not q.stats.due)
q = convoy()
q.ship:move({0,0,0,0})
tick(q)
tick(q,31)
clean(q)
fail = "^blacksun_fighter"
q = convoy()
clean(q)
assert(not q.stats.due)
fail = nil
q = convoy()
notify(LOGGEDOUT,q)
clean(q)
for _, cause in ipairs({"timeout","disabled","offline","newShip","jump"}) do
	q = convoy()
	if cause == "disabled" then q.ship.disabled = true
	elseif cause == "offline" then q.offline = true
	elseif cause == "newShip" then q.ship.id = uid()
	elseif cause == "jump" then q.ship.zone = "space_lok" end
	tick(q, cause == "timeout" and 901 or 3)
	clean(q)
	assert(not q.stats.due)
end
now = 61200 + 419
q = pilot("corellia")
assert(option(screen(q,"list"),"convoy"))
now = now + 1
screen(q,"convoy")
assert(not q.tick and not option(screen(q,"list"),"convoy"))
print("PASS partial payout, lost convoy, range, partial spawn, deadline, drive, logout, ship and zone changes")

-- SWG-102. Use the actual posting/menu chain and stand-ins for zone switches,
-- timed holds, object creation and the native resource handoff.
function Entity:getTemplateObjectPath() return self.template or "object/ship/xwing.iff" end
function Entity:getSlottedObject(slot) assert(slot == "inventory") return self end
function Entity:isContainerFullRecursive() return self.full end
function Entity:destroyObjectFromWorld() objects[self.id] = nil end
function Entity:deliverStationIron()
	if self.noOre then return end
	self.units = (self.units or 0) + 200
	return "Test iron"
end
local function templateFile(path)
	assert(io.open(base .. path:gsub("%.iff$", ".lua"))):close()
end
function giveItem(inv, path)
	templateFile(path)
	if inv.refuse then return end
	assert(not inv.item)
	inv.item = path
	return path
end
function spawnSceneObject(zone,path,x,z,y)
	templateFile(path)
	local node = Entity:new{id=uid(), zone=zone, template=path, x=x, z=z, y=y}
	objects[node.id] = node
	return node
end
local function jump(p, station)
	p.station = station
	p.zone = StationJobs.routes[station].zone
	p.ship.zone = p.zone
	p.ship:move({0,0,0,0})
	tick(p)
end
for station, route in pairs(StationJobs.routes) do
	for round=100,101 do
		for _,mode in ipairs({"freight","smuggle"}) do
			local pt, label, zone = StationTrades.point(station,mode,round,0)
			assert(pt[4] and label and zone ~= route.zone)
		end
	end
end
now = 60000
for _,model in ipairs({"basic_z95", "basic_tiefighter", "basic_hutt_light"}) do
	local basic = pilot("corellia")
	basic.ship.template = "object/ship/" .. model .. ".iff"
	local file = assert(io.open(base .. "object/ship/" .. model .. ".lua"))
	assert(file:read("*a"):find(basic.ship.template, 1, true))
	file:close()
	for _,job in ipairs({"freight", "smuggle"}) do
		assert(option(screen(basic,"trades"),job))
		local rejected = screen(basic,job)
		assert(rejected.stop and rejected.text:find("hyperdrive is required",1,true))
		clean(basic)
		assert(not basic.stats.due and not basic.stats.next)
	end
	start(basic,"mine")
	screen(basic,"cancel")
	screen(basic,"confirm")
	clean(basic)
end
print("PASS all three basic ships reject both cargo jobs without blocking local work")
p = pilot("corellia")
p.ship.template = "object/ship/prototype_z95.iff"
start(p,"freight")
assert(p.marker.zone == "space_tatooine")
screen(p,"unload")
assert(not p.stats.due)
jump(p,"tatooine")
assert(option(screen(p,"list"),"unload"))
screen(p,"unload")
clean(p)
screen(p,"cash")
screen(p,"cash")
assert(p.cash == 1800)
q = pilot("corellia")
start(q,"freight")
jump(q,"lok")
clean(q)
assert(not q.stats.due)
print("PASS cargo routes, hyperdrive, destination-only unloading, wrong jump and payment")

now = 60000
p = pilot("corellia")
start(p,"smuggle")
jump(p,"endor")
p.ship:move({0,-5268,-1500,5209})
tick(p)
tick(p,15)
clean(p)
assert(not p.stats.due)
p = pilot("corellia")
start(p,"smuggle")
jump(p,"endor")
p.ship:move({0,-5268,-1500,5209})
tick(p)
arrive(p)
assert(role(p,"raider").target == p.ship)
tick(p,12)
clean(p)
screen(p,"cash")
assert(p.cash == 3240)
print("PASS smuggling scan, seizure, escape, interceptor and timed handoff")

local function field(mode)
	local p = pilot("tatooine")
	start(p,mode)
	arrive(p)
	local node = assert(role(p,"site"))
	p.ship.z = p.ship.z + 250
	tick(p,14)
	assert(p.marker[2] == p.ship.x and p.marker[3] == p.ship.z - 250)
	arrive(p)
	tick(p,12)
	assert(p.marker[2] > node.x and not p.stats.due)
	arrive(p)
	tick(p,12)
	assert(not objects[node.id] and option(screen(p,"list"),"keep"))
	clean(p)
	return p
end
p = field("salvage")
p.full = true
screen(p,"keep")
assert(not p.item and p.stats.due == "1400")
p.full,p.refuse = false,true
screen(p,"keep")
assert(p.stats.due == "1400")
p.refuse = false
screen(p,"keep")
screen(p,"cash")
assert(p.item and p.cash == 0 and p.stats.paid == "1")
q = field("mine")
q.ship.noOre = true
screen(q,"keep")
assert(q.stats.due == "1600")
q.ship.noOre = false
screen(q,"keep")
screen(q,"keep")
screen(q,"cash")
assert(q.ship.units == 200 and q.cash == 0 and q.stats.paid == "1")
q = field("mine")
screen(q,"cash")
screen(q,"keep")
assert(q.cash == 1440 and not q.ship.units)
p = pilot("lok")
start(p,"mine")
arrive(p)
local node = role(p,"site")
notify(LOGGEDOUT,p)
clean(p)
assert(not objects[node.id] and not p.stats.due)
print("PASS two-stage salvage and mining, interrupted work, inventory retry, exclusive rewards and site cleanup")

-- Exhaust the rotating trade routes, including the two pairs of stations
-- that share a sector. Resolve ports independently from the world data.
local locations = {}
local source = assert(io.open(base .. "managers/space/space_manager.lua"))
for line in source:lines() do
	local name,x,z,y = line:match('templateFile%s*=%s*"spacestation_(%w+)",%s*x%s*=%s*([%d.-]+),%s*z%s*=%s*([%d.-]+),%s*y%s*=%s*([%d.-]+)')
	if name and StationJobs.routes[name] then locations[name] = {name,tonumber(x),tonumber(z),tonumber(y)} end
end
source:close()

local function checkRoute(origin, mode, round)
	local route = StationJobs.routes[origin]
	now = round*600 - route.offset + 470
	local pilot = pilot(origin)
	start(pilot,mode)
	local wp = pilot.marker
	local dest
	for name,pt in pairs(locations) do
		local r = StationJobs.routes[name]
		local expected = mode == "freight" and pt or r[1+round%2]
		local error = 0
		for i=2,4 do error = math.max(error,math.abs(expected[i]-wp[i])) end
		if error <= 1 and r.zone == wp.zone then
			assert(not dest)
			dest = name
		end
	end
	assert(dest and wp.zone ~= route.zone)
	assert(not option(screen(pilot,"list"),"unload"))
	now = now + 135 -- the origin posting has rotated
	jump(pilot,dest)
	assert(pilot.marker.zone == wp.zone and pilot.marker[1] ~= wp[1])
	for i=2,4 do assert(pilot.marker[i] == wp[i]) end
	for other,r in pairs(StationJobs.routes) do
		if other ~= dest and r.zone == wp.zone then
			pilot.station = other
			assert(not option(screen(pilot,"unload"),"unload") and not pilot.stats.due)
		end
	end
	pilot.station = dest
	if mode == "freight" then
		assert(option(screen(pilot,"list"),"unload"))
		screen(pilot,"unload")
	else
		assert(not option(screen(pilot,"list"),"unload"))
		arrive(pilot)
		assert(role(pilot,"raider") and pilot.tick, dest)
		tick(pilot,11)
		assert(not pilot.stats.due)
		tick(pilot,1)
	end
	clean(pilot)
	screen(pilot,"cash")
	screen(pilot,"cash")
	assert(pilot.cash == (mode == "freight" and 1800 or 3240) and pilot.stats.paid == "1")
	return dest
end

local count = 0
for station in pairs(StationJobs.routes) do
	for round=100,111 do
		local freight = checkRoute(station,"freight",round)
		local smuggle = checkRoute(station,"smuggle",round)
		assert(freight ~= smuggle)
		count = count+2
	end
end
assert(count == 240)
print("PASS 240 cargo postings against real port positions, shifts, shared sectors, destination markers and net cash")

local runs = 0
for station, route in pairs(StationJobs.routes) do
	for round=100,105 do
		for _,mode in ipairs({"mine","salvage"}) do
			now = round*600-route.offset
			local worker = pilot(station)
			start(worker,mode)
			local first = worker.marker
			arrive(worker)
			local scenery = assert(role(worker,"site"))
			tick(worker,mode=="mine" and 12 or 9)
			local second = worker.marker
			assert(first[2]+840==second[2] and first[3]==second[3] and first[4]==second[4])
			for _,pt in ipairs({first,second}) do
				for i=2,4 do assert(math.abs(pt[i]) < 7500) end
			end
			arrive(worker)
			tick(worker,mode=="mine" and 12 or 9)
			clean(worker)
			assert(not objects[scenery.id])
			worker.full = true
			screen(worker,"keep")
			assert(not worker.item and not worker.ship.units and not worker.stats.paid)
			worker.full = false
			screen(worker,"keep")
			screen(worker,"cash")
			assert(worker.cash == 0 and worker.stats.paid=="1")
			assert(mode=="mine" and worker.ship.units==200 or mode=="salvage" and worker.item)
			runs = runs+1
		end
	end
end
assert(runs==120)
print("PASS 120 mining and salvage routes with full inventory, retry, all materials and no second reward")

local missions = 0
for station,route in pairs(StationJobs.routes) do
	for round=100,101 do
		for _,mode in ipairs({"local","elite","convoy"}) do
			now = round*600-route.offset+479
			local hunter = pilot(station)
			hunter.stats.paid = "2"
			start(hunter,mode)
			local start = route[1+round%2]
			local goal = route[2-round%2]
			for i=2,4 do assert(hunter.marker[i]==start[i]) end
			now = now + 125
			arrive(hunter)
			if mode=="convoy" then
				local first,second = role(hunter,"first"),role(hunter,"second")
				assert(first.goal==goal[1] and second.goal==goal[1])
				first:move(goal)
				second:move(goal)
				hunter.ship:move(goal)
				tick(hunter)
			else
				if mode=="elite" then
					assert(notify(DESTROYEDSHIP,hunter,role(hunter,"wing"))==0 and not hunter.stats.due)
				end
				local leader = role(hunter,"leader")
				leader.zone,leader.dead = "",true
				objects[leader.id] = nil
				tick(hunter)
				assert(hunter.tick and not hunter.stats.due)
				notify(DESTROYEDSHIP,hunter,leader)
			end
			clean(hunter)
			screen(hunter,"cash")
			local net = {["local"]=1350, elite=3150, convoy=2160}
			assert(hunter.cash==net[mode] and hunter.stats.paid=="3")
			missions = missions+1
		end
	end
end
assert(missions==60)
print("PASS 60 combat routes, both directions across shift changes, delayed kill callback and wingman exclusion")

-- Two pilots may be working at the same coordinates. Each owns one piece
-- of temporary scenery. Removing one must not disturb the other's hold.
for _,mode in ipairs({"salvage","mine"}) do
	now = 66000
	local first,second = pilot("naboo"),pilot("naboo")
	start(first,mode)
	start(second,mode)
	arrive(first)
	arrive(second)
	local one,two = role(first,"site"),role(second,"site")
	assert(one and two and one ~= two and one.x == two.x and one.z == two.z and one.y == two.y)
	local stale = first.tick
	notify(LOGGEDOUT,first)
	assert(not objects[one.id] and objects[two.id] == two and not first.stats.due)
	clean(first)
	second.ship.z = second.marker[3] + 151
	tick(second,12)
	assert(second.message:find("Contact lost") and role(second,"site") == two)
	second.ship.z = second.marker[3] + 150
	tick(second)
	local duration = mode == "mine" and 12 or 9
	tick(second,duration-1)
	assert(second.marker[2] < two.x)
	tick(second,1)
	assert(second.marker[2] > two.x)
	screen(second,"cancel")
	screen(second,"confirm")
	assert(not objects[two.id] and not second.stats.due)
	clean(second)
	now = now + 59
	assert(not option(screen(second,"list"),mode) and not option(screen(second,"list"),"trades"))
	now = now + 1
	start(first,mode)
	StationJobs:tick(first,stale)
	assert(first.marker and not role(first,"site"))
	arrive(first)
	local removed = role(first,"site")
	objects[removed.id] = nil
	tick(first)
	clean(first)
	assert(not first.stats.due and first.message:find("Site contact lost"))
	start(second,mode)
	arrive(second)
	local lastSite = role(second,"site")
	tick(second,900)
	clean(second)
	assert(not objects[lastSite.id] and not second.stats.due)
end
print("PASS overlapping sites, isolated cleanup, vertical boundary, lost scenery and expired holds")

-- Reaching the correct sector is not a licence to leave it again. A smuggler
-- must complete a fresh hold even after driving off the one interceptor.
for _,mode in ipairs({"smuggle","freight"}) do
	now = 60000
	local hauler = pilot("corellia")
	start(hauler,mode)
	jump(hauler,mode == "freight" and "tatooine" or "endor")
	jump(hauler,"corellia")
	clean(hauler)
	assert(not hauler.stats.due and hauler.message:find("sector abandoned"))
end
now = 60000
local runner = pilot("corellia")
start(runner,"smuggle")
jump(runner,"endor")
arrive(runner)
local interceptor = role(runner,"raider")
interceptor.dead = true
runner.ship.z = runner.marker[3] + 201
tick(runner,12)
assert(not runner.marked[interceptor.id] and runner.marked[12] and runner.message:find("Contact lost"))
runner.ship.z = runner.marker[3] + 200
tick(runner)
tick(runner,11)
assert(not runner.stats.due and not role(runner,"raider"))
tick(runner,1)
clean(runner)
assert(runner.stats.due == "3600")
screen(runner,"cash")
assert(runner.cash == 3240)
print("PASS cargo sector abandonment, interceptor removal and interrupted drop at 200 m")

-- The displayed offer and settlement must follow the same gross price.
-- Use an uneven value to catch rounding the fee in the wrong direction.
now = 60000
local buyer = pilot("corellia")
buyer.stats.paid = "2"
local function checkPrice(menu,action,price)
	local choice = assert(option(menu,action))
	assert(menu.options[choice][1]:find(tostring(price),1,true), menu.options[choice][1])
end
for mode,gross in pairs(StationTrades.prices) do
	StationTrades.prices[mode] = 2001
	checkPrice(screen(buyer,"trades"),mode,1801)
	StationTrades.prices[mode] = gross
end
for mode,gross in pairs(StationJobs.prices) do
	StationJobs.prices[mode] = 2001
	checkPrice(screen(buyer,"list"),mode,1801)
	StationJobs.prices[mode] = gross
end
buyer.stats.due = "2001"
checkPrice(screen(buyer,"list"),"cash",1801)
screen(buyer,"cash")
assert(buyer.cash == 1801 and buyer.message:find("200 credit station commission"))
print("PASS changed gross prices drive all seven postings and the net claim including fee rounding")

-- All preceding runs used the older spawn function. On updated builds the
-- label must be supplied at creation, before the player receives a baseline.
function spawnNamedSceneObject(zone,path,x,z,y,parent,w,dx,dy,dz,name)
	assert(parent == 0 and w == 0 and dx == 1 and dy == 0 and dz == 0)
	local node = spawnSceneObject(zone,path,x,z,y)
	node.name = name
	return node
end
for mode,label in pairs({mine="Iron asteroid", salvage="Salvage wreck"}) do
	local worker = pilot("naboo")
	start(worker,mode)
	arrive(worker)
	assert(role(worker,"site").name == label, "missing dispatch label: " .. mode)
	notify(LOGGEDOUT,worker)
	clean(worker)
end
print("PASS station-created sites have job-specific object names")

-- The fee applies to the combined claim. Rounding down the fee per
-- survivor can overstate the two-ship payout when rewards are retuned.
local oldPrice = StationJobs.prices.convoy
StationJobs.prices.convoy = 1206
local escort = pilot("corellia")
local offered = screen(escort,"list")
local text = offered.options[assert(option(offered,"convoy"))][1]
assert(text:find("1086",1,true) and text:find("2171",1,true), text)
start(escort,"convoy")
arrive(escort)
role(escort,"first"):move(escort.marker)
role(escort,"second"):move(escort.marker)
escort.ship:move(escort.marker)
tick(escort)
clean(escort)
checkPrice(screen(escort,"list"),"cash",2171)
screen(escort,"cash")
assert(escort.cash == 2171)
StationJobs.prices.convoy = oldPrice
print("PASS rounded convoy fees preserve the exact one- and two-survivor quotes")

-- Check the last two ticks of each station countdown, including the second
-- before a new shift. An expired job must close instead of showing zero.
local timerPilot = pilot("talus")
for remaining = 2, 1, -1 do
	local duration = remaining == 1 and "1 second" or "2 seconds"
	now = 60000 + 480 - remaining
	local open = screen(timerPilot,"list")
	assert(option(open,"convoy") and open.text:find("Distress call closes in " .. duration .. ".",1,true),open.text)
	now = 60000 + 600 - remaining
	local closed = screen(timerPilot,"list")
	assert(not option(closed,"convoy") and closed.text:find("Next convoy signal in " .. duration .. ".",1,true),closed.text)
	timerPilot.stats.next = "60600"
	assert(screen(timerPilot,"list").text == "Dispatch will reopen in " .. duration .. ".")
	timerPilot.stats.next = nil
end
now = 60600
start(timerPilot,"mine")
now = now + 898
assert(screen(timerPilot,"list").text:find("2 seconds left.",1,true))
now = now + 1
assert(screen(timerPilot,"list").text:find("1 second left.",1,true))
now = now + 1
assert(screen(timerPilot,"list").text == "Contract closed.")
clean(timerPilot)
print("PASS singular and plural timers at dispatch, convoy opening, closing and contract expiry")
