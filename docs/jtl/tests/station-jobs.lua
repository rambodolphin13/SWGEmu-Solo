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
	return self:getDistanceToPosition3d(other.x, other.z, other.y) <= r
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

-- The board is independent of the old pilot timer and marker.
now = 60600
start(p,"convoy")
StationJobs:tick(p,old)
assert(p.marker and not role(p,"first"))
arrive(p)
local a,b = role(p,"first"), role(p,"second")
assert(a.goal and a.goal == b.goal and role(p,"raider").target == a)
local endPoint = p.marker
p.ship:move(endPoint)
a:move(endPoint)
b:move({0,endPoint[2]+900,endPoint[3],endPoint[4]})
tick(p)
assert(role(p,"reinforcement").target == b and p.tick)
b:move(endPoint)
tick(p)
clean(p)
screen(p,"cash")
assert(p.cash == 3510 and p.stats.paid == "2")
now = now + 61
start(p,"elite")
arrive(p)
assert(notify(DESTROYEDSHIP,p,role(p,"wing")) == 0)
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
p = pilot("corellia")
p.ship.template = "object/ship/xwing_basic.iff"
screen(p,"trades")
screen(p,"freight")
assert(not p.tick)
p.ship.template = nil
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
