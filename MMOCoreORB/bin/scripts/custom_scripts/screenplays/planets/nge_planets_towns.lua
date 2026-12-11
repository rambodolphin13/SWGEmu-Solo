-- Solo (goal 7): town life at Kachirho (Kashyyyk) and Mensix (Mustafar). Generated 2026-12-10 by
-- scratchpad tools/towns.py: ground spots are flat open terrain (DevKit terrain.py), heights from the terrain.
-- Neither snapshot has working terminals (only static props), so the bank, bazaar and mission terminals are placed
-- here. Runs only when the zone is enabled. docs/planets/KASHYYYK.md, MUSTAFAR.md.

NgePlanetsTowns = ScreenPlay:new {
	numberOfActs = 1,
	screenplayName = "NgePlanetsTowns",

	-- {template, x, z, y, heading (degrees), mood}
	mobiles = {
		kashyyyk_main = {
			{"kachirho_guard", -628.0, 18.9, -106.0, 90, ""},
			{"kachirho_guard", -624.0, 18.9, -82.0, 90, ""},
			{"kachirho_guard", -508.0, 18.8, -114.0, 270, ""},
			{"kachirho_guard", -520.0, 18.9, -122.0, 225, ""},
			{"kachirho_merchant", -564.0, 18.9, -118.0, 0, ""},
			{"kachirho_merchant", -560.0, 18.6, -94.0, 180, ""},
			{"kachirho_citizen", -540.0, 18.2, -102.0, 315, "conversation"},
			{"kachirho_citizen", -544.0, 18.1, -98.0, 135, "conversation"},
			{"kachirho_citizen", -600.0, 18.4, -74.0, 163, ""},
			{"kachirho_citizen", -604.0, 18.8, -58.0, 166, "happy"},
			{"kachirho_citizen", -564.0, 18.8, -74.0, 27, ""},
			{"kachirho_citizen", -532.0, 17.9, -82.0, 202, "conversation"},
			{"kachirho_citizen", -556.0, 18.0, -90.0, 236, ""},
			{"kachirho_citizen", -516.0, 18.8, -94.0, 172, ""},
			{"kachirho_citizen", -588.0, 18.8, -100.0, 225, "happy"},
			{"kachirho_citizen", -594.0, 18.9, -106.0, 45, "conversation"},
			{"kachirho_bartender", -464.0, 158.1, -17.5, 180, "neutral"},
			{"kachirho_citizen", -454.8, 158.4, -24.0, 310, "conversation"},
			{"kachirho_citizen", -456.8, 158.4, -27.0, 310, "conversation"},
			{"kachirho_citizen", -470.2, 158.4, -28.0, 50, "conversation"},
			{"kachirho_citizen", -473.2, 158.4, -25.0, 50, "conversation"},
			{"kachirho_citizen", -452.8, 158.4, -21.0, 310, "conversation"},
			{"kachirho_citizen", -475.2, 158.4, -22.0, 50, "conversation"},
		},
		mustafar = {
			{"mensix_guard", -2489.0, 230.0, 1660.0, 270, ""},
			{"mensix_guard", -2489.0, 230.0, 1646.0, 270, ""},
			{"mensix_guard", -2500.0, 225.1, 1666.0, 90, ""},
			{"mensix_guard", -2544.0, 224.2, 1656.0, 270, ""},
			{"mensix_miner", -2556.0, 222.8, 1650.0, 90, "conversation"},
			{"mensix_miner", -2548.0, 223.7, 1650.0, 270, "conversation"},
			{"mensix_miner", -2556.0, 222.8, 1658.0, 90, ""},
			{"mensix_miner", -2488.0, 225.1, 1650.0, 270, "conversation"},
			{"mensix_miner", -2492.0, 225.1, 1650.0, 90, "conversation"},
			{"mensix_miner", -2530.0, 225.1, 1644.0, 47, ""},
			{"mensix_bartender", -2514.0, 225.1, 1659.0, 270, "neutral"},
			{"mensix_miner", -2514.0, 225.1, 1662.5, 180, "conversation"},
			{"patron_nikto", -2510.1, 225.1, 1660.2, 241, "conversation"},
			{"patron_devaronian", -2510.1, 225.1, 1655.8, 299, "conversation"},
			{"mensix_miner", -2514.0, 225.1, 1653.5, 0, "conversation"},
			{"patron_ithorian", -2517.9, 225.1, 1655.8, 61, "conversation"},
			{"patron_quarren", -2517.9, 225.1, 1660.2, 119, "conversation"},
		},
	},

	-- {terminal, x, z, y, heading (degrees)}
	terminals = {
		kashyyyk_main = {
			{"object/tangible/terminal/terminal_bank.iff", -584.0, 18.9, -128.0, 90},
			{"object/tangible/terminal/terminal_bazaar.iff", -584.0, 18.8, -132.0, 90},
			{"object/tangible/terminal/terminal_mission.iff", -584.0, 18.9, -136.0, 90},
		},
		mustafar = {
			{"object/tangible/terminal/terminal_bank.iff", -2528.0, 225.1, 1650.0, 180},
			{"object/tangible/terminal/terminal_bazaar.iff", -2532.0, 225.1, 1650.0, 180},
			{"object/tangible/terminal/terminal_mission.iff", -2536.0, 224.9, 1650.0, 180},
		},
	},
}

registerScreenPlay("NgePlanetsTowns", true)

function NgePlanetsTowns:start()
	for planet, list in pairs(self.mobiles) do
		if isZoneEnabled(planet) then
			for i = 1, #list do
				local m = list[i]
				local pMobile = spawnMobile(planet, m[1], 300, m[2], m[3], m[4], m[5], 0)

				if pMobile ~= nil then
					-- Posted town NPCs stay at their spots, as in the stock city screenplays (cities/city.lua).
					AiAgent(pMobile):addObjectFlag(AI_STATIC)

					if m[6] ~= "" then
						CreatureObject(pMobile):setMoodString(m[6])
					end
				end
			end

			local terms = self.terminals[planet]

			for i = 1, #terms do
				local t = terms[i]
				local rad = math.rad(t[5])
				spawnSceneObject(planet, t[1], t[2], t[3], t[4], 0, math.cos(rad / 2), 0, math.sin(rad / 2), 0)
			end
		end
	end
end
