-- Civilian work uses the station board's one active contract, navigation
-- marker, expiry, ship identity and settlement. No squadron cargo flags.
StationTrades = {
	prices = { freight = 2000, smuggle = 3600, salvage = 1400, mine = 1600 },
}

local ports = {
	-- Station positions in managers/space/space_manager.lua (X, Z, Y).
	corellia = { "Corellia", 6520, -5374, -2600 },
	talus = { "Talus", -6346, -5275, -3957 },
	naboo = { "Naboo", -2491, 905, -6461 },
	rori = { "Rori", 6226, -4451, 485 },
	dantooine = { "Dantooine", 1359, -742, -5902 },
	dathomir = { "Dathomir", -7079, 2879, -4294 },
	tatooine = { "Tatooine", 2312, -5873, 1865 },
	endor = { "Endor", -5268, -1500, 5209 },
	lok = { "Lok", -6235, -5342, 114 },
	yavin4 = { "Yavin IV", -5570, -5168, -5235 },
}
-- Neighbours must be in different sectors even for Talus and Rori.
local circuit = { "corellia", "tatooine", "naboo", "lok", "dantooine",
	"talus", "yavin4", "rori", "dathomir", "endor" }

local shipments = {
	freight = { "vaporator seals", "hydroponic trays", "droid servos", "medical scanners" },
	smuggle = { "forged transit codes", "embargoed holorecordings", "unlicensed spice" },
}
local parts = {
	{ "Durasteel plating", "armor/arm_corellian_cheap_durasteel" },
	{ "Gallofree light booster", "booster/bst_gallofree_light" },
	{ "Corellian CAP1 capacitor", "weapon_capacitor/cap_corellian_cruiser_grade_cap1" },
}
local models = {
	mine = "object/static/space/asteroid/asteroid_iron_medium_03.iff",
	salvage = "object/static/space/debris/cargo_destroyed_large_a.iff",
}
local function destination(station, mode, round)
	if not shipments[mode] then return station end
	local direction = round % 2 == 0 and 1 or -1
	if mode == "smuggle" then direction = -direction end
	for i, name in ipairs(circuit) do
		if station == name then return circuit[(i - 1 + direction) % #circuit + 1] end
	end
end

local function heading(station)
	local system = StationJobs.routes[station].zone:sub(7)
	local label = ports[station][1]
	if station ~= system then label = label .. " (" .. ports[system][1] .. " space)" end
	return label
end

function StationTrades.title(station, mode, round)
	local list = shipments[mode]
	if list then
		return list[1 + round % #list] .. " to " .. heading(destination(station, mode, round))
	end
	if mode == "mine" then return "Iron asteroid - two seams" end
	return "Wreck recovery - " .. parts[round % #parts + 1][1]
end

function StationTrades.list(station, round, screen, option)
	screen:setCustomDialogText("Use one ship throughout. Cargo needs a hyperdrive. Salvage and mining stay in this sector. Pick a material reward or take the listed payment after fees.")
	local function payment(mode) return StationJobs.netPayment(StationTrades.prices[mode]) .. " cr" end
	option("Freight - " .. StationTrades.title(station, "freight", round) .. " (" .. payment("freight") .. ")", "freight")
	option("Smuggle - " .. StationTrades.title(station, "smuggle", round) .. " (" .. payment("smuggle") .. ")", "smuggle")
	option(StationTrades.title(station, "salvage", round) .. " or " .. payment("salvage"), "salvage")
	option("Mine 200 units of iron or take " .. payment("mine"), "mine")
	option("Back to dispatch", "list")
end

function StationTrades.instructions(mode)
	if mode == "freight" then return "Jump directly there. Hail the named station and select Unload on its job board." end
	if mode == "smuggle" then return "Jump directly there. Avoid the station by 1.5 km and hold within 200 m of the drop for 12 seconds. Expect pirates." end
	if mode == "mine" then return "A drill is included. Hold within 150 m of each of two marked seams for 12 seconds." end
	return "Hold within 150 m of each marker for 9 seconds to locate the recorder and recover the component."
end

-- The accepted posting fixes the destination and the site even if the board
-- rotates during transit. The two work faces stand off from the scenery.
local function site(station, mode, round)
	local r = StationJobs.routes[station]
	local shift = (round % 3 - 1) * 300
	return { models[mode], math.floor((r[1][2] + r[2][2]) / 2) + shift,
		math.floor((r[1][3] + r[2][3]) / 2) + (mode == "mine" and 850 or -850),
		math.floor((r[1][4] + r[2][4]) / 2) }
end

function StationTrades.point(station, mode, round, phase)
	local dest = destination(station, mode, round)
	local route = StationJobs.routes[dest]
	if mode == "freight" then
		return ports[dest], "Unload at " .. heading(dest), route.zone
	elseif mode == "smuggle" then
		return route[1 + round % 2], "Covert transfer - " .. heading(dest), route.zone
	end
	local point = site(station, mode, round)
	local first = phase == 0
	point[2] = point[2] + (first and -420 or 420)
	local label = first and "Wreck - flight recorder" or "Wreck - recover component"
	if mode == "mine" then label = first and "Iron - first seam" or "Iron - second seam" end
	return point, label, route.zone
end

function StationTrades.allowed(k, zone)
	local mode = readStringData(k .. "mode")
	if not shipments[mode] then return false end
	local dest = destination(readStringData(k .. "station"), mode, readData(k .. "round"))
	return StationJobs.routes[dest].zone == zone
end

function StationTrades.bonus(mode, round)
	if mode == "mine" then return "iron" end
	if mode == "salvage" then return tostring(round % #parts + 1) end
	return ""
end

function StationTrades.material(p)
	local claim = readScreenPlayData(p, "StationJobs", "material")
	if claim == "iron" then return "200 units of crafting iron" end
	local part = parts[tonumber(claim)]
	if part then return part[1] end
end

function StationTrades.deliver(p, ship)
	local inv = SceneObject(p):getSlottedObject("inventory")
	if not inv or SceneObject(inv):isContainerFullRecursive() then return nil end
	local claim = readScreenPlayData(p, "StationJobs", "material")
	if claim == "iron" then
		local name = ShipObject(ship):deliverStationIron()
		if name then return "200 units of " .. name end
	else
		local part = parts[tonumber(claim)]
		if part and giveItem(inv, "object/tangible/ship/components/" .. part[2] .. ".iff", -1) then
			return part[1]
		end
	end
end

function StationTrades.cleanup(k)
	local oid = readData(k .. "site")
	if oid ~= 0 then
		local node = getSceneObject(oid)
		local expected = models[readStringData(k .. "mode")]
		if node and expected and SceneObject(node):getTemplateObjectPath() == expected then
			SceneObject(node):destroyObjectFromWorld()
		end
	end
	for _, field in ipairs({"site", "arrived", "scan", "hold", "contact"}) do deleteData(k .. field) end
end

local function hold(k, p, inside, seconds, tell)
	local began = readData(k .. "hold")
	if not inside then
		if began ~= 0 then
			deleteData(k .. "hold")
			tell(p, "Contact lost. Return to the marker and hold position again.")
		end
	elseif began == 0 then
		writeData(k .. "hold", os.time())
		tell(p, "Contact established. Hold for " .. seconds .. " seconds.")
	else
		return os.time() - began >= seconds
	end
	return false
end

-- Cargo stays in the dispatch manifest on the pilot's original ship. Avoid
-- overwriting a squadron inspection or delivery quest's cargo string.
function StationTrades.unload(k, station)
	local origin = readStringData(k .. "station")
	return readStringData(k .. "mode") == "freight"
		and station == destination(origin, "freight", readData(k .. "round"))
end

function StationTrades.tick(api, k, p, ship, mode, round, phase)
	local station = readStringData(k .. "station")
	local dest = destination(station, mode, round)
	local point, label, zone = StationTrades.point(station, mode, round, phase)
	local price = StationTrades.prices[mode]
	local range = api.distance(ship, point)
	if shipments[mode] then
		if SceneObject(ship):getZoneName() ~= zone then
			if readData(k .. "arrived") ~= 0 then return api.finish(p, "Delivery sector abandoned.") end
			return
		end
		if readData(k .. "arrived") == 0 then
			writeData(k .. "arrived", 1)
			api.marker(p, point, label, zone)
			api.tell(p, "Arrived in the delivery sector. " .. label .. ".")
		end
		if mode == "freight" then return end

		-- A jump or a detour can bring a smuggler close to customs. Give
		-- warning and time to leave before seizing this manifest only.
		local scan = readData(k .. "scan")
		if api.distance(ship, ports[dest]) < 1500 then
			deleteData(k .. "hold")
			if scan == 0 then
				writeData(k .. "scan", os.time())
				api.tell(p, "Customs scan! Move 1.5 km from the station within 15 seconds.")
			elseif os.time() - scan >= 15 then
				return api.finish(p, "Customs seized the contraband. No payment.")
			end
			return
		elseif scan ~= 0 then
			deleteData(k .. "scan")
			api.tell(p, "Customs lost the signal. Proceed to the drop.")
		end
		if range <= 1100 and readData(k .. "contact") == 0 then
			if not api.spawn(p, "raider", "blacksun_fighter_s02_tier1", "Cargo interceptor", point, 800, ship) then
				return api.finish(p, "Drop compromised. Manifest withdrawn.")
			end
			writeData(k .. "contact", 1)
			api.tell(p, "Pirate interceptor incoming. Finish the transfer or drive it off.")
		end
		if hold(k, p, range <= 200, 12, api.tell) then
			api.finish(p, "Contraband transferred.", price)
		end
		return
	end

	-- Only create scenery for a pilot who actually visits the assigned
	-- pocket. Never claim or delete one of the sector's permanent objects.
	local oid = readData(k .. "site")
	if oid == 0 then
		if range > 1600 then return end
		local pos = site(station, mode, round)
		local node
		if spawnNamedSceneObject then
			local name = mode == "mine" and "Iron asteroid" or "Salvage wreck"
			node = spawnNamedSceneObject(zone, pos[1], pos[2], pos[3], pos[4], 0, 0, 1, 0, 0, name)
		else
			-- Older builds still provide the site and both navigation markers.
			node = spawnSceneObject(zone, pos[1], pos[2], pos[3], pos[4], 0, 0, 1, 0, 0)
		end
		if not node then return api.finish(p, "Site unavailable. Claim released.") end
		oid = SceneObject(node):getObjectID()
		writeData(k .. "site", oid)
	end
	local node = getSceneObject(oid)
	if not node or SceneObject(node):getZoneName() ~= zone or SceneObject(node):getTemplateObjectPath() ~= models[mode] then
		return api.finish(p, "Site contact lost. Claim released.")
	end
	if not hold(k, p, range <= 150, mode == "mine" and 12 or 9, api.tell) then return end
	if phase == 0 then
		deleteData(k .. "hold")
		writeData(k .. "phase", 1)
		local nextPoint, name = StationTrades.point(station, mode, round, 1)
		api.marker(p, nextPoint, name)
		api.tell(p, mode == "mine" and "First cut complete. Fly around to the second seam."
			or "Recorder decoded. Recover the marked component on the far side.")
	else
		api.finish(p, mode == "mine" and "Iron extracted." or "Component recovered.", price)
	end
end
