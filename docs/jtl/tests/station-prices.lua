-- SWG-062. Use the real station calculation and confirmation path.
ScreenPlay = {new = function(_, t) return t end}
function SceneObject(ship) return ship end
function ShipObject(ship) return ship end
function CreatureObject(player) return player end
dofile("MMOCoreORB/bin/scripts/screenplays/space/spacestations/spacestation.lua")
local station = SpaceStationScreenPlay
local ship = {damage=1200}
function ship:getTotalShipDamage() return self.damage end
function ship:getTemplateObjectPath() return self.path end
function ship:getObjectName() return self.name end
function ship:repairShip(player, fraction, cost, decay)
    assert(fraction == 1 and cost == 100 and decay)
    player.cash = player.cash - cost
end
local player = {cash=99}
function player:getCashCredits() return self.cash end
local root = "object/ship/player/player_"
for _, class in ipairs({"basic", "prototype"}) do
    for _, hull in ipairs({"z95", "hutt_light", "tiefighter"}) do
        ship.name = "personal ship"
        ship.path = root..class.."_"..hull..".iff"
        for i=1,4 do
            assert(station:getRepairCost(ship, i/4) == 25*i, ship.path)
        end
    end
end
assert(not station:hasCreditsForRepair(player,ship,1))
station:repairShip(player,ship,1,nil,true)
assert(player.cash == 99)
player.cash = 100
assert(station:hasCreditsForRepair(player,ship,1))
station:repairShip(player,ship,1,nil,true)
assert(player.cash == 0)
ship.damage = 0
assert(station:getRepairCost(ship,1) == 0)
ship.path, ship.name, ship.damage = root.."xwing.iff", "prototype", 1234
assert(station:getRepairCost(ship,0.25) == 308)
assert(station:getRepairCost(nil,1) == 0)
print("PASS station prices: 24 starter quotes, balance boundaries, full health and ordinary ship")
