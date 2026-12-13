-- Run from SWGEmu-Solo with Lua 5.3. Exercise the stock station handlers
-- with a simulated container that can reject the final transfer.
assert(loadfile("docs/jtl/tests/squadron-master-referrals.lua"))("fixture")
local root = "MMOCoreORB/bin/scripts/screenplays/space/ship_components/"
for _,menu in ipairs({"pilot_seat","ship_operations","ship_turret","escape_pod_hatch"}) do
    dofile(root..menu.."_menu_component.lua")
end

LuaCreatureObject = CreatureObject
LuaShipObject, TangibleObject = SceneObject, SceneObject
SHIPINTERIOR, PILOTINGPOBSHIP, SHIPOPERATIONS, SHIPGUNNER = "deck", "pilot", "ops", "gunner"
SHIP_PILOT_POB, SHIP_OPERATIONS_POB, SHIP_GUNNER0_POB, SHIP_GUNNER1_POB = 15,16,17,18
FACTIONNEUTRAL = 0
local function yes() return true end
local function no() return false end
local function cell() return 100 end
local ship = {isShipObject=yes, canBePilotedBy=yes, hasUpperTurret=yes, hasLowerTurret=yes,
              isUpperTurretFunctional=yes, isLowerTurretFunctional=yes}
function ship:getFaction() return FACTIONNEUTRAL end
function ship:getOwnerID() return 41 end
function ship:ejectPassenger(player,delay)
    assert(player:getObjectID()==42 and delay==4000)
    self.ejected=true
end
local station = {getParentID=cell}
function station:getRootParent() return self.ship end
function station:getSlottedObject(slot) return self.occupied end
function station:transferObject(p,arrangement,notify)
    assert(notify==1 and p.x==0 and p.z==0.5 and p.y==0)
    self.attempted=arrangement
    return not self.reject
end
local p = {isPlayerCreature=yes,isDead=no,isIncapacitated=no,getParentID=cell,
           isInRangeWithObject3d=yes,isPrivileged=yes}
function p:getObjectID() return 42 end
function p:getPlayerObject() return self end
function p:getRootParent() return ship end
function p:storePets() self.stored=true end
function p:setState(key) self.states[key]=true end
function p:clearState(key) self.states[key]=nil end
function p:getPositionX() return self.x end
function p:getPositionZ() return self.z end
function p:getPositionY() return self.y end
function p:setPosition(x,z,y) self.x,self.z,self.y=x,z,y end
function p:sendSystemMessage(text) self.message=text end

local function reset()
    p.states,p.message,p.stored={deck=true},nil,false
    p:setPosition(-8,2,5)
    station.attempted,station.ship,station.reject,station.occupied=nil,ship,false,nil
end
local function onDeck()
    assert(p.x==-8 and p.z==2 and p.y==5 and p.states.deck)
    assert(not p.states.pilot and not p.states.ops and not p.states.gunner)
end
local function check(menu,radial,arrangement,state)
    local function use() menu:handleObjectMenuSelect(station,p,radial) end
    reset()
    station.ship={}
    use()
    assert(not station.attempted and not p.stored)
    onDeck()
    reset()
    station.occupied={}
    use()
    assert(not station.attempted and not p.stored)
    onDeck()
    reset()
    station.reject=true
    use()
    assert(station.attempted==arrangement)
    onDeck()
    reset()
    use()
    assert(p.stored and station.attempted==arrangement and p.states[state] and not p.states.deck)
end
check(PilotSeatMenuComponent,120,15,"pilot")
check(ShipOperationsMenuComponent,120,16,"ops")
check(ShipTurretMenuComponent,120,17,"gunner")
check(ShipTurretMenuComponent,121,18,"gunner")
-- Core3 can reuse a binding for consecutive SceneObject lookups. The second
-- lookup must not redirect position writes from the passenger to the console.
local original, bound = SceneObject, nil
local wrapper = setmetatable({}, {__index=function(_, method)
    return function(_, ...) return bound[method](bound, ...) end
end})
function SceneObject(object) bound=object return wrapper end
station.getPositionX,station.getPositionZ,station.getPositionY=p.getPositionX,p.getPositionZ,p.getPositionY
station.setPosition=p.setPosition
station:setPosition(-4.28,-0.303,0.023)
for _,arrangement in ipairs({15,16,17,18,17}) do
    reset()
    station.ship={}
    assert(not SpaceHelpers:enterShipStation(p,station,"gunner",arrangement))
    onDeck()
    reset()
    station.reject=true
    assert(not SpaceHelpers:enterShipStation(p,station,"gunner",arrangement))
    onDeck()
    reset()
    assert(SpaceHelpers:enterShipStation(p,station,"gunner",arrangement))
    assert(station.x==-4.28 and station.z==-0.303 and station.y==0.023)
end
SceneObject=original
reset()
ShipTurretMenuComponent:handleObjectMenuSelect(station,p,999)
onDeck()
assert(not station.attempted)
station.ship={}
EscapePodHatchMenuComponent:handleObjectMenuSelect(station,p,120)
assert(not ship.ejected)
station.ship=ship
EscapePodHatchMenuComponent:handleObjectMenuSelect(station,p,120)
assert(ship.ejected)
print("Four stock stations, rejected transfers, invalid radial and passenger hatch passed")
