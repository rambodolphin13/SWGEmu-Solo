-- Independent, opt-in work for pilots. The duty journal and squadron
-- observers are never replaced. Coordinates are in server X, Z, Y order.
StationJobs = ScreenPlay:new { className = "StationJobs" }
registerScreenPlay("StationJobs", false)

-- Named points from ship_mobile/patrol_points. Talus and Rori share zones.
StationJobs.routes = {
	talus = { zone = "space_corellia", offset = 0 * 60,
		{ "talus_corsecguards_one_spawner_06", -3055, -5179, -4722 },
		{ "imperial_salvage_two_04", -4587, -2888, -2820 } },
	corellia = { zone = "space_corellia", offset = 1 * 60,
		{ "rebel_patrol_3", 4891, -3215, -1345 },
		{ "talus2corellia_transport_1_05", 3750, -5382, -3688 } },
	dantooine = { zone = "space_dantooine", offset = 2 * 60,
		{ "mining_route_1_09", 1352, -767, -2311 },
		{ "tatooine_privateer_tier4_recovery_two_escort_3", 4000, 500, -4000 } },
	dathomir = { zone = "space_dathomir", offset = 3 * 60,
		{ "hutt_smuggler_route_1_02", -3881, 3962, -3954 },
		{ "tatooine_rebel_tier4_1_a_assassin_5", -5331, 1975, -1560 } },
	endor = { zone = "space_endor", offset = 4 * 60,
		{ "tatooine_imperial_tier3_assassinate1_3", -2017, -532, 5368 },
		{ "tatooine_imperial_tier4_2_escape", -3600, -1300, 2450 } },
	lok = { zone = "space_lok", offset = 5 * 60,
		{ "vortex_mission_1_shuttle_00", -3600, -2900, -600 },
		{ "corellia_rebel_tier2_recovery_duty_6", -5033, -4822, -3028 } },
	naboo = { zone = "space_naboo", offset = 6 * 60,
		{ "naboo_imperial_escort_4", -5176, 3297, -6476 },
		{ "stn_rori_reb_01_c_1", -4479, 1043, -4012 } },
	rori = { zone = "space_naboo", offset = 7 * 60,
		{ "naboo_privateer_tier3_assassinate_2", 4000, -2500, -1500 },
		{ "stn_dantooine_deliveryduty_pickup_01", 6304, -4000, -3064 } },
	tatooine = { zone = "space_tatooine", offset = 8 * 60,
		{ "poi_space_battle_1", -319, -3613, 1968 },
		{ "mos_eisley_police_1_00", 271, -5507, -695 } },
	yavin4 = { zone = "space_yavin4", offset = 9 * 60,
		{ "rebel_route_2_00", -2199, -5312, -4680 },
		{ "fallenstar_recovery_rt_02", -4212, -3708, -2546 } },
}

local warrants = {
	{ "Kessa Thorn", "medical cargo theft" },
	{ "Daro Kett", "false distress signals" },
	{ "Vorren Slate", "hijacking ore carriers" },
	{ "Nima Voss", "attacks on survey crews" },
	{ "Tallis Renn", "raids on evacuation flights" },
}
local cargo = { "bacta", "water condensers", "reactor coils", "food supplies" }
local roles = { "leader", "wing", "first", "second", "raider", "reinforcement" }
-- Gross credits per warrant or per freighter that escapes.
StationJobs.prices = { ["local"] = 1500, elite = 3500, convoy = 1200 }

function StationJobs.netPayment(gross)
	return gross - math.floor(gross / 10)
end

local function id(p) return SceneObject(p):getObjectID() end
local function key(p) return id(p) .. ":StationJobs:" end
local function tell(p, text) CreatureObject(p):sendSystemMessage("Station dispatch - " .. text) end
local function stat(p, field)
	return tonumber(readScreenPlayData(p, "StationJobs", field)) or 0
end
local function save(p, field, value)
	writeScreenPlayData(p, "StationJobs", field, tostring(value))
end

-- A station shares one schedule across pilots. A distress call is open for
-- eight minutes out of ten. Its clock stops mattering once a pilot responds.
local function seconds(n)
	return n .. (n == 1 and " second" or " seconds")
end

local function schedule(route)
	local time = os.time() + route.offset
	return math.floor(time / 600), time % 600
end

local function posting(mode, round, station)
	if StationTrades.prices[mode] then return StationTrades.title(station, mode, round) end
	if mode == "convoy" then
		return cargo[round % #cargo + 1] .. " convoy"
	end
	local target = warrants[(round + (mode == "elite" and 2 or 0)) % #warrants + 1]
	return target[1] .. " - " .. target[2]
end

local function pilotShip(p, zone)
	local ghost = CreatureObject(p):getPlayerObject()
	if not ghost or not PlayerObject(ghost):isOnline() then return end
	local ship = SceneObject(p):getRootParent()
	if ship and SceneObject(ship):isShipObject() and SceneObject(ship):getZoneName() == zone
			and ShipObject(ship):getPilotID() == id(p) and not ShipObject(ship):isShipDestroyed() then
		return ship
	end
end

local function marker(p, point, label, sector)
	local ghost = CreatureObject(p):getPlayerObject()
	if not ghost then return end
	local k = key(p) .. "marker"
	local old = readData(k)
	if old ~= 0 then
		PlayerObject(ghost):removeWaypoint(old, true)
		deleteData(k)
	end
	if point then
		-- A temporary navigation aid with its own ID, never a quest waypoint.
		local oid = PlayerObject(ghost):addWaypoint(sector or SceneObject(p):getZoneName(), label, "",
			point[2], point[3], point[4], WAYPOINT_SPACE, true, true, 0, 0)
		if oid and oid ~= 0 then writeData(k, oid) end
		return oid
	end
end

local function agent(p, role)
	local oid = readData(key(p) .. role)
	if oid == 0 then return end
	local ship = getSceneObject(oid)
	if ship and SceneObject(ship):isShipAiAgent() and ShipAiAgent(ship):getMissionOwnerID() == id(p) then
		return ship
	end
end

local function retire(p, role, lostOnly)
	local k = key(p) .. role
	local oid = readData(k)
	if oid == 0 then return end
	local ship = agent(p, role)
	local alive = ship and not ShipObject(ship):isShipDestroyed()
	if lostOnly and alive then return end
	deleteData(k)
	CreatureObject(p):removeSpaceMissionObject(oid, true)
	if alive then
		-- Suppress the disabled-ship timer before removing a surviving NPC.
		ShipObject(ship):setHyperspacing(true)
		createEvent(2000, "SpaceHelpers", "delayedDestroyShipAgent", ship, "")
	end
end

local function finish(p, reason, gross, callback)
	local k = key(p)
	if readData(k .. "token") == 0 then return end
	deleteData(k .. "token")
	cancelEvent("StationJobs", "tick", p)
	-- An observer returning 1 removes itself.
	if callback ~= "credited" then dropObserver(DESTROYEDSHIP, "StationJobs", "credited", p) end
	if callback ~= "loggedOut" then dropObserver(LOGGEDOUT, "StationJobs", "loggedOut", p) end
	for _, role in ipairs(roles) do retire(p, role) end
	marker(p)
	local mode = readStringData(k .. "mode")
	local round = readData(k .. "round")
	if StationTrades.prices[mode] then StationTrades.cleanup(k) end
	for _, field in ipairs({"station", "mode"}) do deleteStringData(k .. field) end
	for _, field in ipairs({"hull", "deadline", "round", "phase", "lost", "missing"}) do
		deleteData(k .. field)
	end
	save(p, "next", os.time() + 60)
	if gross then
		save(p, "material", StationTrades.bonus(mode, round))
		save(p, "due", gross)
		reason = reason .. " Hail any civilian station and open the job board to collect."
	end
	tell(p, reason)
end

function StationJobs:loggedOut(p)
	if p then finish(p, "Flight ended.", nil, "loggedOut") end
	return 1
end

local function pointNear(ship)
	local s = SceneObject(ship)
	return { "", s:getPositionX(), s:getPositionZ(), s:getPositionY() }
end

local function spawn(p, role, template, name, point, offset, target, friendly)
	local k = key(p)
	local zone = SceneObject(p):getZoneName()
	local ship = spawnShipAgent(template, zone, point[2] + offset, point[3], point[4], target)
	if not ship then return end
	writeData(k .. role, id(ship))
	local ai = ShipAiAgent(ship)
	ai:setMissionOwner(p)
	ai:setDespawnOnNoPlayerInRange(true)
	SceneObject(ship):setCustomObjectName(name)
	local faction = SpaceHelpers:getPlayerShipFactionHash(p)
	if friendly then
		ai:setFixedPatrol()
		ai:setEscort()
		ai:setEscortSpeed(30)
		ShipObject(ship):setShipFactionString(SpaceHelpers:getPlayerShipFactionString(p))
		ai:addSpaceFactionAlly(faction)
		ai:removeSpaceFactionEnemy(faction)
	else
		ai:setWaveAttack()
		TangibleObject(ship):setPvpStatusBit(ATTACKABLE)
		ai:addSpaceFactionEnemy(faction)
		ai:removeSpaceFactionAlly(faction)
		ai:engageShipTarget(target)
	end
	CreatureObject(p):addSpaceMissionObject(id(ship), true)
	return ship
end

local function raid(p, role, freighter, round)
	local side = (round % 2 == 0) and 1 or -1
	local template = (round % 3 == 0) and "blacksun_fighter_s03_tier1" or "blacksun_fighter_s02_tier1"
	return spawn(p, role, template, "Cargo raider", pointNear(freighter), side * 550, freighter)
end

local function startEncounter(p, ship, mode, round, start, destination)
	local k = key(p)
	if mode == "convoy" then
		local a = spawn(p, "first", "freighterheavy_tier1", "Wayfarer One", start, -100, ship, true)
		local b = spawn(p, "second", "freighterheavy_tier1", "Wayfarer Two", start, 100, ship, true)
		if not a or not b or not raid(p, "raider", a, round) then
			return finish(p, "The convoy missed its departure. Contract cancelled.")
		end
		for _, freighter in ipairs({a, b}) do
			ShipAiAgent(freighter):assignFixedPatrolPointsTable({destination[1]})
		end
		marker(p, destination, "Wayfarer convoy - exit beacon")
		tell(p, "Raiders inbound! Stay within 2 km of the convoy. Bring at least one ship to the exit beacon.")
	else
		local elite = mode == "elite"
		local name = posting(mode, round):match("^(.-) %- ")
		local leader = spawn(p, "leader", elite and "bestine_pirate_leader_tier3" or "bestine_pirate_leader_tier1",
			name, start, 0, ship)
		if not leader or (elite and not spawn(p, "wing", "bestine_pirate_tier2", name .. "'s wingman", start, 180, ship)) then
			return finish(p, "The contact slipped away. Contract cancelled.")
		end
		marker(p)
		tell(p, "Transponder confirmed. Destroy " .. name .. (elite and ". The wingman is optional." or "."))
	end
	writeData(k .. "phase", 1)
end

local function distance(ship, point)
	-- Older Core3 builds ignore Z in getDistanceToPosition3d.
	local s = SceneObject(ship)
	local dx, dz, dy = s:getPositionX() - point[2], s:getPositionZ() - point[3], s:getPositionY() - point[4]
	return math.sqrt(dx * dx + dz * dz + dy * dy)
end

local function escort(p, ship, round, destination)
	local k = key(p)
	local survivors, arrived, close = {}, 0, false
	for _, role in ipairs({"first", "second"}) do
		local f = agent(p, role)
		if f and not ShipObject(f):isShipDestroyed() and not ShipObject(f):isShipDisabled() then
			table.insert(survivors, f)
			if distance(f, destination) <= 350 then arrived = arrived + 1 end
			if SceneObject(ship):isInRangeWithObject3d(f, 2000) then close = true end
		elseif readData(k .. role) ~= 0 then
			retire(p, role)
			tell(p, "One freighter lost.")
		end
	end
	if #survivors == 0 then return finish(p, "Convoy lost. No payment.") end

	-- Allow a short pursuit, but require a pilot to be there for the exit.
	if not close then
		local lost = readData(k .. "lost")
		if lost == 0 then
			writeData(k .. "lost", os.time())
			tell(p, "Out of escort range. Return within 30 seconds.")
		elseif os.time() - lost >= 30 then
			return finish(p, "Convoy abandoned.")
		end
	else
		deleteData(k .. "lost")
	end
	local trailing = survivors[#survivors]
	if readData(k .. "phase") == 1 and distance(trailing, destination) < 1800 then
		if not raid(p, "reinforcement", trailing, round + 1) then
			return finish(p, "Second contact failed to form. Contract cancelled.")
		end
		writeData(k .. "phase", 2)
		tell(p, "Second pirate flight approaching the rear transport!")
	end
	if arrived == #survivors and close and distance(ship, destination) <= 1500 then
		return finish(p, arrived == 2 and "Both freighters escaped!" or "One freighter escaped.",
			arrived * StationJobs.prices.convoy)
	end
end

local function routeFor(k)
	return StationJobs.routes[readStringData(k .. "station")]
end

local function currentPilot(p, k, route)
	if not route or os.time() >= readData(k .. "deadline") then return end
	local zone = SceneObject(p):getZoneName()
	if zone ~= route.zone and not StationTrades.allowed(k, zone) then return end
	local ship = pilotShip(p, zone)
	if ship and id(ship) == readData(k .. "hull") and not ShipObject(ship):isShipDisabled() then
		return ship
	end
end

-- Use the game's credited kill (including normal group credit), never a
-- generic destruction notice or a display name shared by another warrant.
function StationJobs:credited(p, victim)
	if not p or not victim then return 0 end
	local k = key(p)
	if readData(k .. "token") == 0 then return 1 end
	local mode = readStringData(k .. "mode")
	if mode == "convoy" or readData(k .. "leader") ~= id(victim)
			or not SceneObject(victim):isShipAiAgent() or ShipAiAgent(victim):getMissionOwnerID() ~= id(p) then
		return 0
	end
	local route = routeFor(k)
	local ship = currentPilot(p, k, route)
	-- DestroyShipTask can detach the NPC before the delayed kill credit.
	-- Its final position survives, but isInRangeWithObject3d rejects a nil zone.
	-- The exact mission-owned leader was spawned in this contract's sector.
	local zone = SceneObject(victim):getZoneName()
	if not ship or (zone ~= "" and zone ~= route.zone) or distance(ship, pointNear(victim)) > 2500 then
		finish(p, "Kill outside contract range. No payment.", nil, "credited")
	else
		-- Do not send the credited kill down the survivor despawn path.
		CreatureObject(p):removeSpaceMissionObject(id(victim), true)
		deleteData(k .. "leader")
		finish(p, "Warrant fulfilled.", StationJobs.prices[mode], "credited")
	end
	return 1
end

local tradeTools = { marker = marker, tell = tell, distance = distance, spawn = spawn, finish = finish }

function StationJobs:tick(p, token)
	if not p then return end
	local k = key(p)
	local active = readData(k .. "token")
	if active == 0 or active ~= tonumber(token) then return end
	local route = routeFor(k)
	local ship = currentPilot(p, k, route)
	if not ship then return finish(p, "Contract ended. Time expired or original flight interrupted.") end
	local mode = readStringData(k .. "mode")
	local round = readData(k .. "round")
	local start, destination = route[1 + round % 2], route[2 - round % 2]
	-- Unmark lost attackers promptly. Leave the leader for delayed kill credit.
	if mode == "convoy" or mode == "smuggle" then
		retire(p, "raider", true)
		if mode == "convoy" then retire(p, "reinforcement", true) end
	elseif mode == "elite" then
		retire(p, "wing", true)
	end
	if StationTrades.prices[mode] then
		StationTrades.tick(tradeTools, k, p, ship, mode, round, readData(k .. "phase"))
	elseif readData(k .. "phase") == 0 then
		if distance(ship, start) <= 850 then
			startEncounter(p, ship, mode, round, start, destination)
		end
	elseif mode == "convoy" then
		escort(p, ship, round, destination)
	else
		local leader = agent(p, "leader")
		if not leader or ShipObject(leader):isShipDestroyed() then
			-- Destruction and credit arrive on separate callbacks.
			if readData(k .. "missing") ~= 0 then return finish(p, "Contact lost without kill credit.") end
			writeData(k .. "missing", 1)
		elseif not SceneObject(ship):isInRangeWithObject3d(leader, 3500) then
			return finish(p, "The fugitive escaped pursuit.")
		end
	end
	if readData(k .. "token") == active then
		createEvent(3000, self.className, "tick", p, token)
	end
end

local function accept(p, ship, station, mode, round)
	local k = key(p)
	local route = StationJobs.routes[station]
	local label = mode == "convoy" and "Wayfarer convoy" or "Last known position"
	local point, sector = route[1 + round % 2], route.zone
	if StationTrades.prices[mode] then
		point, label, sector = StationTrades.point(station, mode, round, 0)
		if sector ~= route.zone and SceneObject(ship):getTemplateObjectPath():find("basic", 1, true) then
			return "A hyperdrive is required for a cargo contract."
		end
	end
	local token = marker(p, point, label, sector)
	if not token or token == 0 then return "No navigation fix. Try again." end
	writeData(k .. "token", token)
	writeData(k .. "round", round)
	writeData(k .. "hull", id(ship))
	writeData(k .. "deadline", os.time() + 900)
	writeStringData(k .. "station", station)
	writeStringData(k .. "mode", mode)
	createObserver(LOGGEDOUT, "StationJobs", "loggedOut", p)
	if mode == "local" or mode == "elite" then
		createObserver(DESTROYEDSHIP, "StationJobs", "credited", p)
	end
	createEvent(3000, "StationJobs", "tick", p, string.format("%.0f", token))
	local text = "15 minutes. "
	if StationTrades.prices[mode] then
		text = text .. StationTrades.instructions(mode)
	elseif mode == "convoy" then
		text = text .. "Fly to the marked point. "
		text = text .. "Keep the freighters alive to the exit beacon."
	else
		text = text .. "Fly to the marker. Destroy the fugitive and stay within 2.5 km for credit."
	end
	tell(p, posting(mode, round, station) .. ". " .. text)
	return text
end

local function endScreen(screen, text)
	screen:setCustomDialogText(text)
	screen:setStopConversation(true)
end

local function settled(p)
	save(p, "due", 0)
	save(p, "material", "")
	save(p, "paid", stat(p, "paid") + 1)
end

local function collect(p, gross)
	-- Keep one outstanding voucher on the player. Clear it before crediting
	-- cash so reopening the conversation cannot repeat a settled job.
	local amount = StationJobs.netPayment(gross)
	-- CreditObject caps both balances. Keep the voucher if the award would
	-- otherwise be truncated when the excess rolls over into the bank.
	local wallet = CreatureObject(p)
	local cap = 2000000000
	if (cap - wallet:getCashCredits()) + (cap - wallet:getBankCredits()) < amount then
		return "Credit limit reached. Make room and collect your payment later."
	end
	settled(p)
	wallet:addCashCredits(amount, true)
	local text = string.format("%d credits paid after a %d credit station commission.", amount, gross - amount)
	tell(p, text)
	return text
end

function StationJobs:offer(station, p, npc, screenID, screen)
	local action = screenID:match("^station_job_(%a+)$")
	if not action and screenID ~= "spacestation_" .. station .. "_greeting" then return end
	local route = self.routes[station]
	local ship = pilotShip(p, route.zone)
	if not ship or not npc or not SceneObject(ship):checkInConversationRange(npc) then
		if action then endScreen(screen, "Hail from the pilot seat within station range.") end
		return
	end
	local round, elapsed = schedule(route)
	local k = key(p)
	local active = readData(k .. "token")
	local due = stat(p, "due")
	if not action then
		local note = ""
		if due > 0 then note = " - payment ready"
		elseif active ~= 0 then note = " - on assignment"
		elseif elapsed < 480 then note = " - convoy distress call" end
		screen:addOption("Station job board" .. note, "station_job_list")
		return
	end

	local function option(text, name) screen:addOption(text, "station_job_" .. name) end
	if due > 0 then
		if action == "cash" then return endScreen(screen, collect(p, due)) end
		local material = StationTrades.material(p)
		if action == "keep" and material then
			local received = StationTrades.deliver(p, ship)
			if not received then
				return endScreen(screen, "Delivery unavailable. Check inventory space or try another station. Your claim is still open.")
			end
			settled(p)
			tell(p, "Delivered " .. received .. " to your inventory.")
			return endScreen(screen, "Received " .. received .. ".")
		end
		screen:setCustomDialogText(material and "Keep the material or sell it. The cash offer includes the station fee."
			or "Dispatch has confirmed your report. The station retains a 10% commission.")
		option("Collect " .. StationJobs.netPayment(due) .. " credits", "cash")
		if material then option("Keep " .. material, "keep") end
		return
	end
	if active ~= 0 then
		local mode, when = readStringData(k .. "mode"), readData(k .. "round")
		local home = routeFor(k)
		local remaining = readData(k .. "deadline") - os.time()
		if not currentPilot(p, k, home) then
			finish(p, "Contract expired or flight interrupted.")
			return endScreen(screen, "Contract closed.")
		end
		if action == "confirm" and stat(p, "cancel") == active then
			finish(p, "Contract cancelled.")
			return endScreen(screen, "Assignment released. No payment.")
		elseif action == "cancel" then
			save(p, "cancel", active)
			screen:setCustomDialogText("Withdraw from this assignment and forfeit payment?")
			option("Keep the job", "list")
			option("Release the assignment", "confirm")
			return
		end
		local phase = readData(k .. "phase")
		local origin = readStringData(k .. "station")
		local point, title, sector = home[1 + when % 2], "Rendezvous", home.zone
		if StationTrades.prices[mode] then
			point, title, sector = StationTrades.point(origin, mode, when, phase)
			if StationTrades.unload(k, station) then
				if action == "unload" then
					finish(p, "Freight accepted.", StationTrades.prices.freight)
					return endScreen(screen, "Cargo delivered. Reopen the board to collect payment.")
				end
				option("Unload sealed freight", "unload")
			end
		elseif phase > 0 then
			if mode == "convoy" then
				point, title = home[2 - when % 2], "Convoy exit"
			else
				local target = agent(p, "leader")
				if target then point, title = pointNear(target), "Fugitive sighting" end
			end
		end
		if action == "track" then
			marker(p, point, title, sector)
			return endScreen(screen, "Navigation marker updated.")
		end
		screen:setCustomDialogText(posting(mode, when, origin) .. ". " .. title .. ". " .. seconds(remaining) .. " left.")
		option("Refresh navigation marker", "track")
		option("Abandon job", "cancel")
		return
	end

	if ShipObject(ship):isShipDisabled() then return endScreen(screen, "Repair your ship before taking a job.") end
	local delay = stat(p, "next") - os.time()
	if delay > 0 then return endScreen(screen, "Dispatch will reopen in " .. seconds(delay) .. ".") end
	local paid = stat(p, "paid")
	if StationJobs.prices[action] or StationTrades.prices[action] then
		local shown = readScreenPlayData(p, self.className, "offer")
		if shown ~= station .. "/" .. round or (action == "convoy" and elapsed >= 480) then
			return endScreen(screen, "That posting expired. Hail again for the current board.")
		end
		if action == "elite" and paid < 2 then return endScreen(screen, "Complete two jobs first.") end
		return endScreen(screen, accept(p, ship, station, action, round))
	end
	writeScreenPlayData(p, self.className, "offer", station .. "/" .. round)
	if action == "trades" then return StationTrades.list(station, round, screen, option) end
	local info = "One job per pilot. Stay in this ship for up to 15 minutes. Only cargo runs change sectors. Collect at any civilian station. Prices include a 10% commission."
	if paid < 2 then info = info .. " Veteran hunts unlock after two paid jobs (" .. paid .. "/2)." end
	option("Bounty - " .. posting("local", round)
		.. " (" .. StationJobs.netPayment(StationJobs.prices["local"]) .. " credits)", "local")
	if paid >= 2 then
		option("Veteran bounty + wingman - " .. posting("elite", round)
			.. " (" .. StationJobs.netPayment(StationJobs.prices.elite) .. " credits)", "elite")
	end
	if elapsed < 480 then
		info = info .. " Distress call closes in " .. seconds(480 - elapsed) .. "."
		local one = StationJobs.netPayment(StationJobs.prices.convoy)
		local both = StationJobs.netPayment(2 * StationJobs.prices.convoy)
		-- The fee is rounded once on the combined voucher.
		local reward = one .. " credits per survivor"
		if both ~= 2 * one then
			reward = one .. " credits for one, " .. both .. " for both"
		end
		option("Defend the " .. posting("convoy", round) .. " (" .. reward .. ")", "convoy")
	else
		info = info .. " Next convoy signal in " .. seconds(600 - elapsed) .. "."
	end
	option("Freight, smuggling, salvage and mining", "trades")
	screen:setCustomDialogText(info)
end
