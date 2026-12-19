-- Solo: the Galactic Guide (GOALS.md goal 20, spec docs/guide/GUIDE-SPEC.md).
--
-- A guide droid in the starport hall of every starting city. Talking to it opens a list of topics
-- (custom_scripts/guide/pages.lua); a topic opens its page with Back and, where the topic has a place, a waypoint.
-- No C++ and no client change. Each spawn stands next to the starport's own shipwright or chassis dealer, in the
-- same cell, so it is inside the hall.

GalacticGuide = ScreenPlay:new {
	numberOfActs = 1,

	mobile = "galactic_guide",

	-- Starting cities (datatables/creation/starting_locations): starport hall cell and a spot beside the stock
	-- starport NPCs (screenplays/cities/<city>.lua). x, z, y are local to the cell.
	spawns = {
		{ city = "Mos Eisley", planet = "tatooine", cell = 1106372, x = -6.0, z = 0.639422, y = 67.6, heading = 180 },
		{ city = "Mos Espa", planet = "tatooine", cell = 1261655, x = -6.0, z = 0.639422, y = 67.7, heading = 180 },
		{ city = "Bestine", planet = "tatooine", cell = 1026828, x = -6.0, z = 0.639422, y = 67.9, heading = 180 },
		-- Coronet and Dearic: the main hall is the cell where the stock commoners stand, not the shipwright's
		-- (a spot behind a wall there). 2.3, 67.9 is where Mos Eisley's chassis dealer stands in the same building.
		{ city = "Coronet", planet = "corellia", cell = 1855675, x = 2.3, z = 0.639422, y = 67.9, heading = 165 },
		{ city = "Tyrena", planet = "corellia", cell = 1935687, x = -3.0, z = 0.639422, y = 67.2, heading = 180 },
		{ city = "Theed", planet = "naboo", cell = 1692101, x = 3.0, z = 0.7, y = -71.4, heading = 180 },
		{ city = "Moenia", planet = "naboo", cell = 4215410, x = 2.8, z = 0.639422, y = 67.1, heading = 180 },
		{ city = "Dearic", planet = "talus", cell = 3175356, x = 2.3, z = 0.639422, y = 67.9, heading = 165 },
		{ city = "Narmle", planet = "rori", cell = 4635437, x = -1.5, z = 0.639422, y = 67.0, heading = 180 },
	},
}

registerScreenPlay("GalacticGuide", true)

function GalacticGuide:start()
	if (GalacticGuidePages == nil) then
		printLuaError("GalacticGuide: custom_scripts/guide/pages.lua did not load; no guides spawned.")
		return
	end

	for i = 1, #self.spawns, 1 do
		local s = self.spawns[i]

		if (isZoneEnabled(s.planet)) then
			local pNpc = spawnMobile(s.planet, self.mobile, 0, s.x, s.z, s.y, s.heading, s.cell)

			if (pNpc == nil) then
				printLuaError("GalacticGuide: failed to spawn the guide in " .. s.city .. " (cell " .. s.cell .. ").")
			end
		end
	end
end

-- Topic list -----------------------------------------------------------------------------------------------------

function GalacticGuide:openTopics(pPlayer, pNpc)
	if (pPlayer == nil) then
		return
	end

	local sui = SuiListBox.new("GalacticGuide", "topicsCallback")

	if (pNpc ~= nil) then
		sui.setTargetNetworkId(SceneObject(pNpc):getObjectID())
	end

	sui.setForceCloseDistance(0)
	sui.setTitle("Galactic Guide")
	sui.setPrompt("Pick a topic. Each page explains one thing that is special about this galaxy.")

	for i = 1, #GalacticGuidePages, 1 do
		sui.add(GalacticGuidePages[i].title, tostring(i))
	end

	sui.sendTo(pPlayer)
end

function GalacticGuide:topicsCallback(pPlayer, pSui, eventIndex, args)
	if (pPlayer == nil or eventIndex == 1) then
		return
	end

	local row = tonumber(args)

	if (row == nil or row < 0) then
		return
	end

	self:openPage(pPlayer, row + 1)
end

-- One page -------------------------------------------------------------------------------------------------------

-- Page text can name the owner's offline settings (config.lua Core3.Offline): {catchUpHours} becomes "48 hours".
-- Without the server function (an older core3) the defaults are shown.
function GalacticGuide:pageText(page)
	local hours, days = 48, 7

	if (getOfflineSettings ~= nil) then
		local h, d = getOfflineSettings()

		if (type(h) == "number" and type(d) == "number") then
			hours, days = h, d
		end
	end

	local function count(n, unit)
		return n .. " " .. unit .. (n == 1 and "" or "s")
	end

	local text = string.gsub(page.text, "{catchUpHours}", count(hours, "hour"))
	text = string.gsub(text, "{clockJumpDays}", count(days, "day"))
	return text
end

function GalacticGuide:openPage(pPlayer, pageIndex)
	local page = GalacticGuidePages[pageIndex]

	if (page == nil) then
		return
	end

	writeData(SceneObject(pPlayer):getObjectID() .. ":galacticGuide:page", pageIndex)

	local sui = SuiListBox.new("GalacticGuide", "pageCallback")
	sui.setForceCloseDistance(0)
	sui.setTitle("Galactic Guide: " .. page.title)
	sui.setPrompt(self:pageText(page))
	sui.add("<< Back to the topics", "back")

	local wp = self:pickWaypoint(pPlayer, page)

	if (wp ~= nil) then
		sui.add("Add a waypoint: " .. self:shortLabel(wp.label), "waypoint")
	end

	sui.sendTo(pPlayer)
end

function GalacticGuide:pageCallback(pPlayer, pSui, eventIndex, args)
	if (pPlayer == nil or eventIndex == 1) then
		return
	end

	local row = tonumber(args)
	local pageIndex = readData(SceneObject(pPlayer):getObjectID() .. ":galacticGuide:page")
	local page = GalacticGuidePages[pageIndex]

	if (row == nil or row < 0 or page == nil) then
		return
	end

	if (row == 0) then
		self:openTopics(pPlayer, nil)
		return
	end

	local wp = self:pickWaypoint(pPlayer, page)

	if (wp == nil) then
		self:openPage(pPlayer, pageIndex)
		return
	end

	local pGhost = CreatureObject(pPlayer):getPlayerObject()

	if (pGhost ~= nil) then
		PlayerObject(pGhost):addWaypoint(wp.planet, wp.label, "", wp.x, 0, wp.y, WAYPOINT_BLUE, true, true, 0)
		CreatureObject(pPlayer):sendSystemMessage("Galactic Guide: a waypoint to " .. self:shortLabel(wp.label) .. " (" .. self:planetName(wp.planet) .. ") is in your datapad.")
	end

	self:openPage(pPlayer, pageIndex)
end

-- Waypoints ------------------------------------------------------------------------------------------------------

-- "Jawa market (Galactic Guide)" -> "Jawa market"
function GalacticGuide:shortLabel(label)
	local short = string.gsub(label, " %(Galactic Guide%)$", "")
	return short
end

function GalacticGuide:planetName(planet)
	return string.upper(string.sub(planet, 1, 1)) .. string.sub(planet, 2)
end

-- World x, y of the building that holds a cell, or nil if the cell isn't loaded.
function GalacticGuide:cellPosition(cellID)
	local pCell = getSceneObject(cellID)

	if (pCell == nil) then
		return nil
	end

	local pBuilding = SceneObject(pCell):getParent()

	if (pBuilding == nil) then
		return nil
	end

	return SceneObject(pBuilding):getWorldPositionX(), SceneObject(pBuilding):getWorldPositionY()
end

function GalacticGuide:pageWaypoints(page)
	local list = {}

	if (page.waypoints ~= nil) then
		for i = 1, #page.waypoints, 1 do
			local w = page.waypoints[i]

			if (w.cell ~= nil) then
				local x, y = self:cellPosition(w.cell)

				if (x ~= nil) then
					table.insert(list, { planet = w.planet, x = x, y = y, label = w.label })
				end
			else
				table.insert(list, { planet = w.planet, x = w.x, y = w.y, label = w.label })
			end
		end
	end

	if (page.waypointSource == "buffers" and DancerBufferSpawns ~= nil and DancerBufferSpawns.spawnLocations ~= nil) then
		local locs = DancerBufferSpawns.spawnLocations

		for i = 1, #locs, 1 do
			local x, y = self:cellPosition(locs[i].cellID)

			if (x ~= nil) then
				table.insert(list, { planet = locs[i].planet, x = x, y = y, label = "Cantina buffers (Galactic Guide)" })
			end
		end
	end

	return list
end

-- The nearest place on the player's planet, else the first one in the list.
function GalacticGuide:pickWaypoint(pPlayer, page)
	local list = self:pageWaypoints(page)

	if (#list == 0) then
		return nil
	end

	local planet = SceneObject(pPlayer):getZoneName()
	local px = SceneObject(pPlayer):getWorldPositionX()
	local py = SceneObject(pPlayer):getWorldPositionY()
	local best = nil
	local bestDistance = 0

	for i = 1, #list, 1 do
		local w = list[i]

		if (w.planet == planet) then
			local d = (w.x - px) * (w.x - px) + (w.y - py) * (w.y - py)

			if (best == nil or d < bestDistance) then
				best = w
				bestDistance = d
			end
		end
	end

	if (best == nil) then
		best = list[1]
	end

	return best
end
