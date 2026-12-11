-- Solo: Zeltros towns (custom planet, docs/planets/ZELTROS.md). Generated 2026-12-10 from the snapshot and terrain:
-- every spot is open, flat ground level with its town (Cinco Lake: by hand, on the shuttleport platform). Only runs when the zeltros zone is enabled.

ZeltrosScreenPlay = CityScreenPlay:new {
	numberOfActs = 1,

	screenplayName = "ZeltrosScreenPlay",

	planet = "zeltros",

	gcwMobs = {
		{"stormtrooper", "rebel_trooper", 160.1, 20.0, -3683.6, 240, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 117.7, 20.0, -3672.5, 120, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 115.4, 20.0, -3650.6, 240, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 128.1, 20.0, -3646.1, 195, 0, "", ""},
		{"stormtrooper_rifleman", "rebel_commando", 84.4, 20.0, -3640.6, 105, 0, "", ""},
		{"stormtrooper_medic", "rebel_medic", 80.3, 20.0, -3631.7, 285, 0, "", ""},
		{"stormtrooper_squad_leader", "rebel_general", 105.3, 20.0, -3677.0, 345, 0, "", ""},
	},

	patrolNpcs = {"businessman_patrol", "commoner_fat_patrol", "commoner_old_patrol", "commoner_patrol", "commoner_naboo_patrol", "noble_patrol", "official_patrol", "scientist_patrol"},

	patrolMobiles = {
		--{patrolPoints, template, x, z, y, direction, cell, mood, combatPatrol}
		{"zel_zeltros_city_1", "patrolNpc", 143.9, 20.0, -3545.8, 255, 0, "", false},
		{"zel_zeltros_city_2", "patrolNpc", 96.4, 20.0, -3586.6, 285, 0, "", false},
		{"zel_zeltros_city_3", "patrolNpc", 175.8, 20.0, -3527.1, 75, 0, "", false},
		{"zel_imir_zel_1", "patrolNpc", 4862.0, 20.0, 3647.7, 210, 0, "", false},
		{"zel_paradise_beach_1", "patrolNpc", -3349.0, 10.0, -2142.4, 345, 0, "", false},
	},

	patrolPoints = {
		--table_name = {{x, z, y, cell, delayAtNextPoint}}
		zel_zeltros_city_1 = {{143.9, 20.0, -3545.8, 0, true}, {181.2, 20.0, -3509.4, 0, true}, {84.0, 20.0, -3592.8, 0, true}, {250.4, 20.0, -3625.4, 0, true}},
		zel_zeltros_city_2 = {{96.4, 20.0, -3586.6, 0, true}, {97.8, 20.0, -3600.6, 0, true}, {204.0, 20.0, -3649.7, 0, true}, {121.6, 20.0, -3664.0, 0, true}},
		zel_zeltros_city_3 = {{175.8, 20.0, -3527.1, 0, true}, {144.1, 20.0, -3498.1, 0, true}, {119.1, 20.0, -3566.7, 0, true}, {246.5, 20.0, -3530.7, 0, true}},
		zel_imir_zel_1 = {{4862.0, 20.0, 3647.7, 0, true}, {4807.0, 20.0, 3539.7, 0, true}, {4912.9, 20.0, 3577.5, 0, true}, {4831.4, 20.0, 3504.8, 0, true}},
		zel_paradise_beach_1 = {{-3349.0, 10.0, -2142.4, 0, true}, {-3309.3, 10.0, -2129.5, 0, true}, {-3356.6, 10.0, -2119.5, 0, true}, {-3320.6, 10.0, -2150.3, 0, true}},
	},

	stationaryCommoners = {"commoner", "commoner_fat", "commoner_naboo", "commoner_old"},
	stationaryNpcs = {"businessman", "noble", "entertainer", "explorer", "gambler", "pilot", "traveller", "artisan", "info_broker", "scientist"},

	--{respawn, x, z, y, direction, cell, mood}
	stationaryMobiles = {
		-- Zeltros City
		{1, 49.8, 20.0, -3560.0, 75, 0, "conversation"},
		{1, 137.0, 20.0, -3526.6, 300, 0, ""},
		{1, 239.9, 20.0, -3602.3, 45, 0, "conversation"},
		{1, 116.0, 20.0, -3647.0, 345, 0, ""},
		{1, 237.4, 20.0, -3648.6, 75, 0, ""},
		{1, 58.3, 20.0, -3653.1, 270, 0, ""},
		{1, 104.5, 20.0, -3475.1, 240, 0, ""},
		{1, 105.5, 20.0, -3610.7, 285, 0, ""},
		{1, 247.4, 20.0, -3503.2, 285, 0, ""},
		{1, 91.9, 20.0, -3463.2, 315, 0, ""},
		{1, 127.1, 20.0, -3523.7, 270, 0, "conversation"},
		{1, 124.1, 20.0, -3488.8, 0, 0, ""},
		{1, 54.1, 20.0, -3640.0, 195, 0, "conversation"},
		{1, 133.2, 20.0, -3535.1, 75, 0, ""},
		-- Zeltros City Shuttleport
		{1, -902.3, 20.0, -3299.6, 15, 0, ""},
		{1, -838.4, 20.0, -3269.4, 225, 0, "conversation"},
		{1, -879.3, 21.0, -3219.2, 30, 0, "conversation"},
		{1, -906.0, 20.0, -3282.2, 240, 0, "conversation"},
		-- Imir Zel
		{1, 4763.0, 20.0, 3616.2, 210, 0, "conversation"},
		{1, 4861.5, 20.0, 3483.3, 15, 0, ""},
		{1, 4895.2, 20.0, 3510.6, 120, 0, ""},
		{1, 4843.0, 20.0, 3501.1, 255, 0, ""},
		{1, 4922.3, 20.0, 3592.3, 210, 0, ""},
		{1, 4895.2, 20.0, 3561.0, 315, 0, ""},
		-- Paradise Beach
		{1, -3339.2, 10.0, -2047.6, 315, 0, ""},
		{1, -3406.1, 10.0, -2126.1, 120, 0, "conversation"},
		{1, -3409.9, 10.0, -2118.3, 270, 0, "conversation"},
		{1, -3389.8, 10.0, -2110.6, 180, 0, ""},
		{1, -3370.2, 10.0, -2106.9, 90, 0, ""},
		{1, -3347.1, 10.0, -2103.3, 105, 0, "conversation"},
	},

	--{template, respawn, x, z, y, direction, cell, mood}
	mobiles = {
		-- Zeltros City
		{"naboo_police", 60, 68.7, 20.0, -3560.6, 195, 0, ""},
		{"naboo_police", 60, 102.3, 20.0, -3651.0, 330, 0, ""},
		{"naboo_police", 60, 208.6, 20.0, -3508.3, 270, 0, ""},
		{"naboo_police", 60, 244.6, 20.0, -3549.2, 300, 0, ""},
		{"naboo_police_officer", 60, 215.1, 20.0, -3541.1, 0, 0, ""},
		{"naboo_police_chief", 60, 120.6, 20.0, -3539.0, 195, 0, ""},
		{"trainer_artisan", 1, 157.8, 20.0, -3526.4, 180, 0, ""},
		{"trainer_brawler", 1, 67.6, 20.0, -3481.7, 90, 0, ""},
		{"trainer_entertainer", 1, 231.3, 20.0, -3612.0, 165, 0, ""},
		{"trainer_marksman", 1, 102.0, 20.0, -3550.0, 75, 0, ""},
		{"trainer_medic", 1, 207.3, 20.0, -3543.5, 225, 0, ""},
		{"trainer_scout", 1, 168.6, 20.0, -3537.4, 330, 0, ""},
		{"trainer_architect", 1, 31.9, 20.0, -3597.3, 315, 0, ""},
		{"trainer_armorsmith", 1, 124.5, 20.0, -3533.0, 180, 0, ""},
		{"trainer_chef", 1, 116.4, 20.0, -3595.7, 0, 0, ""},
		{"trainer_combatmedic", 1, 118.5, 20.0, -3513.6, 75, 0, ""},
		{"trainer_creaturehandler", 1, 228.2, 20.0, -3537.0, 45, 0, ""},
		{"trainer_dancer", 1, 114.0, 20.0, -3508.1, 135, 0, ""},
		{"trainer_doctor", 1, 127.1, 20.0, -3541.4, 30, 0, ""},
		{"trainer_droidengineer", 1, 167.8, 20.0, -3693.8, 45, 0, ""},
		{"trainer_imagedesigner", 1, 78.4, 20.0, -3604.4, 180, 0, ""},
		{"trainer_merchant", 1, 228.8, 20.0, -3548.0, 330, 0, ""},
		{"trainer_musician", 1, 219.8, 20.0, -3666.5, 30, 0, ""},
		{"trainer_politician", 1, 65.5, 20.0, -3593.2, 45, 0, ""},
		{"trainer_ranger", 1, 152.2, 20.0, -3661.8, 30, 0, ""},
		{"trainer_tailor", 1, 138.5, 20.0, -3479.7, 225, 0, ""},
		{"trainer_weaponsmith", 1, 272.2, 21.2, -3531.5, 270, 0, ""},
		{"trainer_bioengineer", 1, 163.0, 20.0, -3506.7, 15, 0, ""},
		{"trainer_pistol", 1, 96.7, 20.0, -3471.8, 120, 0, ""},
		{"trainer_rifleman", 1, 114.7, 20.0, -3625.3, 135, 0, ""},
		{"trainer_carbine", 1, 217.2, 20.0, -3480.9, 330, 0, ""},
		{"trainer_1hsword", 1, 221.6, 20.0, -3633.4, 30, 0, ""},
		{"trainer_2hsword", 1, 190.5, 20.0, -3532.8, 60, 0, ""},
		{"trainer_polearm", 1, 255.3, 20.0, -3655.7, 210, 0, ""},
		{"trainer_unarmed", 1, 249.4, 20.0, -3651.1, 210, 0, ""},
		{"trainer_smuggler", 1, 248.8, 20.0, -3495.7, 45, 0, ""},
		{"trainer_bountyhunter", 1, 127.9, 20.0, -3556.7, 150, 0, ""},
		{"trainer_commando", 1, 207.3, 20.0, -3522.2, 195, 0, ""},
		{"trainer_squadleader", 1, 105.1, 20.0, -3668.9, 240, 0, ""},
		{"junk_dealer", 60, 246.3, 20.0, -3463.7, 30, 0, ""},
		-- Zeltros City Shuttleport
		{"naboo_police", 60, -827.1, 20.0, -3261.0, 255, 0, ""},
		{"naboo_police", 60, -810.3, 20.0, -3233.0, 60, 0, ""},
		-- Imir Zel
		{"naboo_police", 60, 4802.7, 20.0, 3496.8, 210, 0, ""},
		{"naboo_police", 60, 4887.4, 20.0, 3548.2, 105, 0, ""},
		{"naboo_police_officer", 60, 4816.0, 20.0, 3523.1, 180, 0, ""},
		{"trainer_artisan", 1, 4925.2, 20.0, 3603.8, 285, 0, ""},
		{"trainer_brawler", 1, 4751.7, 20.0, 3636.7, 225, 0, ""},
		{"trainer_entertainer", 1, 4875.6, 20.0, 3532.7, 195, 0, ""},
		{"trainer_marksman", 1, 4913.6, 20.0, 3525.4, 270, 0, ""},
		{"trainer_medic", 1, 4834.2, 20.0, 3656.7, 240, 0, ""},
		{"trainer_scout", 1, 4888.6, 20.0, 3517.1, 240, 0, ""},
		{"junk_dealer", 60, 4870.6, 20.0, 3515.1, 255, 0, ""},
		-- Paradise Beach
		{"naboo_police", 60, -3306.6, 10.0, -2145.7, 285, 0, ""},
		{"naboo_police", 60, -3363.6, 10.0, -2103.7, 270, 0, ""},
		{"trainer_entertainer", 1, -3360.8, 10.0, -2091.2, 270, 0, ""},
		{"trainer_dancer", 1, -3357.4, 10.0, -2105.8, 90, 0, ""},
		{"trainer_musician", 1, -3415.3, 10.0, -2132.5, 285, 0, ""},
		{"junk_dealer", 60, -3410.1, 10.0, -2104.8, 345, 0, ""},
		-- Cinco Lake (on the shuttleport platform)
		{"naboo_police", 60, 4163.0, 6.3, -1838.0, 90, 0, ""},
		{"naboo_police", 60, 4163.0, 6.3, -1829.5, 90, 0, ""},
	},
}

registerScreenPlay("ZeltrosScreenPlay", true)

function ZeltrosScreenPlay:start()
	if (isZoneEnabled(self.planet)) then
		self:spawnMobiles()
		self:spawnGcwMobiles()
		self:spawnPatrolMobiles()
		self:spawnStationaryMobiles()
	end
end

function ZeltrosScreenPlay:spawnMobiles()
	local mobiles = self.mobiles

	for i = 1, #mobiles, 1 do
		local mob = mobiles[i]

		-- {template, respawn, x, z, y, direction, cell, mood}
		local pMobile = spawnMobile(self.planet, mob[1], mob[2], mob[3], mob[4], mob[5], mob[6], mob[7])

		if (pMobile ~= nil) then
			if mob[8] ~= "" then
				CreatureObject(pMobile):setMoodString(mob[8])
			end

			AiAgent(pMobile):addObjectFlag(AI_STATIC)

			if mob[1] == "junk_dealer" then
				AiAgent(pMobile):setConvoTemplate("junkDealerFineryConvoTemplate")
			end

			if CreatureObject(pMobile):getPvpStatusBitmask() == 0 then
				CreatureObject(pMobile):clearOptionBit(AIENABLED)
			end
		end
	end
end
