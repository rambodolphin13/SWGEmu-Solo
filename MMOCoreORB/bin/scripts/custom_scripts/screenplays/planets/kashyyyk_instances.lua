-- Solo (goal 7): Kashyyyk instance zones as separate zones (docs/planets/KASHYYYK.md, "Instance zones").
-- Ways in and out between kashyyyk_main and the six NGE instance zones, plus a few creatures in each.
-- Every link and spawn is only set up when both of its zones are in ZonesEnabled, so with the instance zones off
-- this does nothing. To drop a zone, take it out of ZonesEnabled and ExtraPlanets; to drop all of them, also
-- remove this file's include line in custom_scripts/screenplays/screenplays.lua.
--
-- The zone gates are the NGE gate doors already in the snapshots (ids below). Gate lines, arrival points and the
-- Myyydril Caverns entry follow Stardust 3 (AGPL Core3 fork, levarrishawk/Stardust-3,
-- screenplays/kashyyyk/kashyyyk_zone_transitions.lua and myyydril_caverns.lua), which took them from the live
-- datatables/travel/zone_transition.tab. Not ported: Stardust's hunting licence check, space-dungeon copies,
-- quests. The hunting grounds -> south dungeons gate is a Solo choice (live reached the islands by pilot).

KashyyykInstances = ScreenPlay:new {
	numberOfActs = 1,
	screenplayName = "KashyyykInstances",

	useRange = 16,

	-- door: snapshot object id of the gate door; to: {zone, x, z, y} where the player arrives. Heights are the terrain
	-- height (DevKit terrain.py): the server floor test hits the tree canopy in these zones (z 104-154 at the gates).
	links = {
		{door = 12583046, zone = "kashyyyk_main", text = "Enter the Dead Forest", to = {"kashyyyk_dead_forest", 84, 26, -460}},
		{door = 12648958, zone = "kashyyyk_dead_forest", text = "Enter Kachirho", to = {"kashyyyk_main", -756, 18, 245}},

		{door = 12583043, zone = "kashyyyk_main", text = "Enter the Hunting Grounds", to = {"kashyyyk_hunting", 658, 8, 666}},
		{door = 12715210, zone = "kashyyyk_hunting", text = "Enter Kachirho", to = {"kashyyyk_main", 203, 18, -425}},

		{door = 12583045, zone = "kashyyyk_main", text = "Enter the Rryatt Trail", to = {"kashyyyk_rryatt_trail", -3817.3, 171.7, 3361.3}},
		{door = 12976453, zone = "kashyyyk_rryatt_trail", text = "Enter Kachirho", to = {"kashyyyk_main", -63, 19, 827}},

		-- Blackscale Processing Camp: arrival as in Stardust's trando_slave_camp.lua
		{door = 12583044, zone = "kashyyyk_main", text = "Blackscale Processing Camp", to = {"kashyyyk_north_dungeons", -3277.7, 20.0, 2853.1}},
		{door = 12779825, zone = "kashyyyk_north_dungeons", text = "Enter Kachirho", to = {"kashyyyk_main", 415, 18.3, 962}},

		{door = 12715211, zone = "kashyyyk_hunting", text = "Travel to the Kashyyyk islands", to = {"kashyyyk_south_dungeons", -3080, 15.5, 3378}},
		{door = 12845254, zone = "kashyyyk_south_dungeons", text = "Enter the Hunting Grounds", to = {"kashyyyk_hunting", -87, 23.9, -249}},
	},

	-- Myyydril Caverns (kashyyyk_pob_dungeons, building 12910646): in through the cave door in the Dead Forest,
	-- out through a door placed in cell hall1 (Stardust myyydril_data.lua row 915).
	caverns = {
		zone = "kashyyyk_pob_dungeons",
		building = 12910646,
		entranceZone = "kashyyyk_dead_forest",
		entranceDoor = 12648959,
		inside = {-4, -4, -12},
		exitDoor = {"object/tangible/door/thm_kash_cave_myyydril_door.iff", -4.13, -0.31, -0.06, 180},
		outside = {-242, 38, 302},
	},

	-- {zone, mobile, x, z, y, heading, cell name (pob_dungeons only)}; z is the terrain height (DevKit terrain.py),
	-- on the Rryatt Trail the walkway height (the trail has no server floor collision: /teleport lands at z 0).
	spawns = {
		{"kashyyyk_dead_forest", "kash_webweaver", 60, 26.8, -400, 0},
		{"kashyyyk_dead_forest", "kash_webweaver", 110, 39.5, -390, 180},
		{"kashyyyk_dead_forest", "kash_minstyngar", -200, 42.7, 260, 90},

		{"kashyyyk_hunting", "kash_uller", 600, 8.4, 600, 45},
		{"kashyyyk_hunting", "kash_bantha", 560, 33.6, 640, 90},
		{"kashyyyk_hunting", "kash_mouf", 620, 19.1, 560, 270},

		{"kashyyyk_rryatt_trail", "kash_walluga", -3771.8, 169.2, 3390.9, 222},
		{"kashyyyk_rryatt_trail", "kash_walluga", -3805, 171.7, 3368, 180},
		{"kashyyyk_rryatt_trail", "kash_kkorrwrot", -3805, 171.7, 3352, 0},

		{"kashyyyk_north_dungeons", "trandosian_slaver", -3270, 22.9, 2880, 180},
		{"kashyyyk_north_dungeons", "trandosian_slaver", -3290, 25.4, 2885, 180},
		{"kashyyyk_north_dungeons", "trandosian_slavemaster", -3280, 24.9, 2900, 180},

		{"kashyyyk_south_dungeons", "kash_kkorrwrot", -3060, 33.1, 3330, 0},
		{"kashyyyk_south_dungeons", "kash_katarn", -3110, 14.9, 3320, 0},

		{"kashyyyk_pob_dungeons", "kash_minstyngar", 10.0, -17.3, -40.0, 0, "hall3"},
		{"kashyyyk_pob_dungeons", "kash_minstyngar", 28.4, -21.2, -60.7, 25, "hall6"},
	},
}

registerScreenPlay("KashyyykInstances", true)

function KashyyykInstances:start()
	for i = 1, #self.links do
		local link = self.links[i]

		if isZoneEnabled(link.zone) and isZoneEnabled(link.to[1]) then
			self:setupDoor(link.door, "link" .. i)
		end
	end

	local c = self.caverns

	if isZoneEnabled(c.zone) and isZoneEnabled(c.entranceZone) then
		self:setupDoor(c.entranceDoor, "cavesIn")

		local pBuilding = getSceneObject(c.building)
		local pCell = pBuilding ~= nil and BuildingObject(pBuilding):getNamedCell("hall1") or nil

		if pCell ~= nil then
			local d = c.exitDoor
			local pDoor = spawnSceneObject(c.zone, d[1], d[2], d[3], d[4], SceneObject(pCell):getObjectID(), math.rad(d[5]))

			if pDoor ~= nil then
				self:setupDoor(SceneObject(pDoor):getObjectID(), "cavesOut")
			end
		else
			print("KashyyykInstances: Myyydril Caverns building or cell hall1 not found")
		end
	end

	for i = 1, #self.spawns do
		self:spawn(self.spawns[i])
	end
end

function KashyyykInstances:setupDoor(doorID, action)
	local pDoor = getSceneObject(doorID)

	if pDoor == nil then
		print("KashyyykInstances: door " .. doorID .. " not found (" .. action .. ")")
		return
	end

	writeStringData("KashyyykInstances:door:" .. doorID, action)
	SceneObject(pDoor):setObjectMenuComponent("KashyyykInstanceDoorMenuComponent")
end

function KashyyykInstances:spawn(row)
	local zone = row[1]

	if not isZoneEnabled(zone) then
		return
	end

	local parent = 0

	if row[7] ~= nil then
		local pBuilding = getSceneObject(self.caverns.building)
		local pCell = pBuilding ~= nil and BuildingObject(pBuilding):getNamedCell(row[7]) or nil

		if pCell == nil then
			return
		end

		parent = SceneObject(pCell):getObjectID()
	end

	spawnMobile(zone, row[2], 300, row[3], row[4], row[5], row[6], parent)
end

function KashyyykInstances:getAction(pDoor)
	if pDoor == nil then
		return ""
	end

	return readStringData("KashyyykInstances:door:" .. SceneObject(pDoor):getObjectID())
end

function KashyyykInstances:getText(action)
	if action == "cavesIn" then
		return "Enter the Myyydril Caverns"
	elseif action == "cavesOut" then
		return "Enter the Dead Forest"
	end

	local i = tonumber(string.sub(action, 5))
	local link = i ~= nil and self.links[i] or nil

	return link ~= nil and link.text or ""
end

function KashyyykInstances:canUse(pDoor, pPlayer)
	if pDoor == nil or pPlayer == nil or not SceneObject(pPlayer):isPlayerCreature() then
		return false
	end

	return SceneObject(pPlayer):getZoneName() == SceneObject(pDoor):getZoneName()
		and SceneObject(pPlayer):getDistanceTo(pDoor) <= self.useRange
end

function KashyyykInstances:travel(pPlayer, zone, x, z, y, parent)
	if not isZoneEnabled(zone) then
		CreatureObject(pPlayer):sendSystemMessage("That destination is currently unavailable.")
		return
	end

	if CreatureObject(pPlayer):isRidingMount() then
		CreatureObject(pPlayer):dismount()
	end

	SceneObject(pPlayer):switchZone(zone, x, z, y, parent or 0)
end

function KashyyykInstances:use(pDoor, pPlayer)
	if not self:canUse(pDoor, pPlayer) then
		return
	end

	local action = self:getAction(pDoor)
	local c = self.caverns

	if action == "cavesIn" then
		local pBuilding = getSceneObject(c.building)
		local pCell = pBuilding ~= nil and BuildingObject(pBuilding):getNamedCell("hall1") or nil

		if pCell ~= nil then
			self:travel(pPlayer, c.zone, c.inside[1], c.inside[2], c.inside[3], SceneObject(pCell):getObjectID())
		end
	elseif action == "cavesOut" then
		self:travel(pPlayer, c.entranceZone, c.outside[1], c.outside[2], c.outside[3], 0)
	else
		local i = tonumber(string.sub(action, 5))
		local link = i ~= nil and self.links[i] or nil

		if link ~= nil then
			self:travel(pPlayer, link.to[1], link.to[2], link.to[3], link.to[4], 0)
		end
	end
end

KashyyykInstanceDoorMenuComponent = {}

function KashyyykInstanceDoorMenuComponent:fillObjectMenuResponse(pDoor, pMenuResponse, pPlayer)
	local action = KashyyykInstances:getAction(pDoor)

	if action ~= "" then
		LuaObjectMenuResponse(pMenuResponse):addRadialMenuItem(20, 3, KashyyykInstances:getText(action))
	end
end

function KashyyykInstanceDoorMenuComponent:handleObjectMenuSelect(pDoor, pPlayer, selectedID)
	if selectedID == 20 then
		KashyyykInstances:use(pDoor, pPlayer)
	end

	return 0
end
