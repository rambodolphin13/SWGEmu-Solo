-- Solo: which ground zones the server config enables (conf/config.lua, then conf/config-local.lua), for manager
-- lists that must only name running zones: resource activeZones, bounty target planets, fishing, GCW scans.
-- A planet added later (docs/planets/ADDING-A-PLANET.md) joins those lists by itself once its zone is enabled:
--
--   dofile("scripts/managers/planet/zones_enabled.lua")
--   if ZoneEnabledInConfig("zeltros") then ... end

local function readEnabledZones()
	local saved = Core3
	local zones = {}

	Core3 = nil

	local ok = pcall(dofile, "conf/config.lua")

	if ok and io ~= nil then
		local f = io.open("conf/config-local.lua", "r")

		if f ~= nil then
			f:close()
			pcall(dofile, "conf/config-local.lua")
		end
	end

	if ok and type(Core3) == "table" and type(Core3.ZonesEnabled) == "table" then
		for _, name in ipairs(Core3.ZonesEnabled) do
			zones[name] = true
		end
	end

	Core3 = saved

	return zones
end

EnabledZonesInConfig = EnabledZonesInConfig or readEnabledZones()

function ZoneEnabledInConfig(name)
	return EnabledZonesInConfig[name] == true
end
