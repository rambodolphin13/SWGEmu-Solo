-- Solo (goal 7, nge_ships_pob): one gunner seat per turret room, for multi-crew ships with more than two turrets.
-- Stock ShipTurretMenuComponent offers only the upper and lower seat (gunner 0 and 1). Each seat object here is a
-- server template named ..._gunnerN.iff; sitting in it puts the player in slot ship_gunnerN_pob, which fires the
-- ship's weapon N (SceneObjectImplementation maps all eight slots; the client's player arrangement has all eight).
SoloTurretSeatMenuComponent = {}

local function gunnerIndex(pTurret)
	local path = SceneObject(pTurret):getTemplateObjectPath()
	local n = string.match(path, "_gunner(%d)%.iff$")
	return tonumber(n)
end

function SoloTurretSeatMenuComponent:fillObjectMenuResponse(pSceneObject, pMenuResponse, pPlayer)
	local menuResponse = LuaObjectMenuResponse(pMenuResponse)
	menuResponse:addRadialMenuItem(120, 3, "@space/space_interaction:turret_upper")
end

function SoloTurretSeatMenuComponent:handleObjectMenuSelect(pTurret, pPlayer, selectedID)
	if (pPlayer == nil or not SceneObject(pPlayer):isPlayerCreature() or pTurret == nil or selectedID ~= 120) then
		return 0
	end

	if (CreatureObject(pPlayer):isIncapacitated() or CreatureObject(pPlayer):isDead()) then
		return 0
	end

	local index = gunnerIndex(pTurret)

	if (index == nil or index < 0 or index > 7) then
		return 0
	end

	if (not CreatureObject(pPlayer):isInRangeWithObject3d(pTurret, 4)) then
		CreatureObject(pPlayer):sendSystemMessage("@system_msg:out_of_range")
		return 0
	end

	local pShip = SceneObject(pPlayer):getRootParent()

	if (pShip == nil or not SceneObject(pShip):isShipObject()) then
		return 0
	end

	local ship = LuaShipObject(pShip)
	local shipFaction = TangibleObject(pShip):getFaction()

	if (shipFaction ~= FACTIONNEUTRAL and shipFaction ~= CreatureObject(pPlayer):getFaction()) then
		CreatureObject(pPlayer):sendSystemMessage("@space/space_interaction:wrong_faction")
		return 0
	end

	if (SceneObject(pTurret):getSlottedObject("ship_gunner" .. index .. "_pob") ~= nil) then
		CreatureObject(pPlayer):sendSystemMessage("@space/space_interaction:turret_occupied")
		return 0
	end

	if (not ship:hasTurret(index)) then
		CreatureObject(pPlayer):sendSystemMessage("@space/space_interaction:no_turret")
		return 0
	elseif (not ship:isTurretFunctional(index)) then
		CreatureObject(pPlayer):sendSystemMessage("@space/space_interaction:turret_disabled")
		return 0
	end

	CreatureObject(pPlayer):storePets()
	CreatureObject(pPlayer):setState(SHIPGUNNER)
	SceneObject(pPlayer):setPosition(0, 0.5, 0)
	SceneObject(pTurret):transferObject(pPlayer, SHIP_GUNNER0_POB + index, 1)
	CreatureObject(pPlayer):clearState(SHIPINTERIOR)

	return 0
end
