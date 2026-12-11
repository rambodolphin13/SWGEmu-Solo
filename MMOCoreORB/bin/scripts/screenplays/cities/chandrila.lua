-- Solo: Chandrila towns (docs/planets/CHANDRILA.md): Hanna City and Nayli Outpost. Generated 2026-12-10 from the
-- snapshot and terrain (DevKit scratch chancity.py, adapted from the Zeltros one): every spot is open, flat ground
-- level with its town. Only runs when the chandrila zone is enabled.

ChandrilaScreenPlay = CityScreenPlay:new {
	numberOfActs = 1,

	screenplayName = "ChandrilaScreenPlay",

	planet = "chandrila",

	gcwMobs = {
		{"stormtrooper", "rebel_trooper", 215.3, 6.0, -2846.5, 225, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 232.2, 6.0, -2898.6, 15, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 256.9, 6.0, -2950.1, 330, 0, "", ""},
		{"stormtrooper", "rebel_trooper", 268.0, 6.0, -2930.8, 195, 0, "", ""},
		{"stormtrooper_rifleman", "rebel_commando", 197.1, 6.0, -2881.8, 255, 0, "", ""},
		{"stormtrooper_medic", "rebel_medic", 223.6, 6.0, -2901.2, 105, 0, "", ""},
		{"stormtrooper_squad_leader", "rebel_general", 248.3, 6.0, -2884.0, 150, 0, "", ""},
	},

	patrolNpcs = {"businessman_patrol", "commoner_fat_patrol", "commoner_old_patrol", "commoner_patrol", "noble_patrol", "official_patrol", "scientist_patrol"},

	patrolMobiles = {
		--{patrolPoints, template, x, z, y, direction, cell, mood, combatPatrol}
		{"chan_hanna_city_1", "patrolNpc", 354.6, 6.0, -3109.5, 270, 0, "", false},
		{"chan_hanna_city_2", "patrolNpc", 441.7, 6.0, -2967.2, 300, 0, "", false},
		{"chan_hanna_city_3", "patrolNpc", 375.5, 6.0, -2917.4, 105, 0, "", false},
		{"chan_nayli_outpost_1", "patrolNpc", -5287.3, 17.4, 248.4, 0, 0, "", false},
	},

	patrolPoints = {
		--table_name = {{x, z, y, cell, delayAtNextPoint}}
		chan_hanna_city_1 = {{354.6, 6.0, -3109.5, 0, true}, {405.8, 6.0, -2848.7, 0, true}, {425.1, 6.0, -2920.5, 0, true}, {320.7, 6.0, -2973.8, 0, true}},
		chan_hanna_city_2 = {{441.7, 6.0, -2967.2, 0, true}, {312.7, 6.0, -2944.5, 0, true}, {312.8, 6.0, -3086.9, 0, true}, {362.9, 6.0, -2815.7, 0, true}},
		chan_hanna_city_3 = {{375.5, 6.0, -2917.4, 0, true}, {449.8, 6.0, -2874.3, 0, true}, {324.0, 6.0, -2909.8, 0, true}, {345.3, 6.0, -3011.3, 0, true}},
		chan_nayli_outpost_1 = {{-5287.3, 17.4, 248.4, 0, true}, {-5245.4, 18.0, 247.8, 0, true}, {-5243.2, 17.4, 230.6, 0, true}, {-5292.8, 17.9, 281.5, 0, true}},
	},

	stationaryCommoners = {"commoner", "commoner_fat", "commoner_old"},
	stationaryNpcs = {"noble", "entertainer", "explorer", "gambler", "pilot", "traveller", "artisan", "info_broker", "scientist"},

	--{respawn, x, z, y, direction, cell, mood}
	stationaryMobiles = {
		-- Hanna City
		{1, 305.5, 6.0, -3066.4, 120, 0, ""},
		{1, 322.2, 6.0, -3024.0, 315, 0, ""},
		{1, 256.2, 6.0, -3075.3, 345, 0, ""},
		{1, 475.6, 6.0, -3144.5, 195, 0, ""},
		{1, 450.7, 6.0, -3052.4, 195, 0, "conversation"},
		{1, 453.7, 6.0, -2995.7, 150, 0, ""},
		{1, 415.9, 6.0, -3030.6, 270, 0, ""},
		{1, 572.2, 6.0, -2900.3, 270, 0, ""},
		{1, 203.3, 6.0, -3055.5, 195, 0, "conversation"},
		{1, 330.4, 6.0, -2895.7, 75, 0, ""},
		{1, 441.1, 6.0, -3021.3, 165, 0, ""},
		{1, 329.8, 6.0, -3148.8, 240, 0, ""},
		{1, 450.3, 6.0, -2892.3, 15, 0, ""},
		{1, 216.4, 6.0, -2883.8, 135, 0, "conversation"},
		{1, 420.5, 6.0, -2954.3, 165, 0, ""},
		{1, 431.8, 6.0, -3018.8, 120, 0, ""},
		-- Nayli Outpost
		{1, -5251.9, 17.0, 221.9, 165, 0, ""},
		{1, -5263.5, 17.6, 241.5, 90, 0, ""},
		{1, -5210.2, 17.4, 227.5, 285, 0, ""},
		{1, -5264.4, 17.3, 231.9, 330, 0, "conversation"},
		{1, -5303.0, 17.5, 269.2, 195, 0, ""},
	},

	--{template, respawn, x, z, y, direction, cell, mood}
	mobiles = {
		-- Hanna City
		{"chandrila_security", 60, 228.3, 6.0, -2931.7, 195, 0, ""},
		{"chandrila_security", 60, 276.2, 6.0, -2837.3, 300, 0, ""},
		{"chandrila_security", 60, 277.2, 6.0, -3013.2, 300, 0, ""},
		{"chandrila_security", 60, 574.4, 6.0, -2878.7, 45, 0, ""},
		{"chandrila_security", 60, 322.9, 6.0, -2866.0, 0, 0, ""},
		{"chandrila_security_captain", 60, 292.5, 6.0, -2918.5, 270, 0, ""},
		{"trainer_artisan", 1, 416.6, 6.0, -3089.9, 105, 0, ""},
		{"trainer_brawler", 1, 457.7, 6.0, -3148.8, 225, 0, ""},
		{"trainer_entertainer", 1, 488.7, 6.0, -2949.0, 195, 0, ""},
		{"trainer_marksman", 1, 333.8, 6.0, -2948.9, 60, 0, ""},
		{"trainer_medic", 1, 370.8, 6.0, -3073.4, 45, 0, ""},
		{"trainer_scout", 1, 332.6, 6.0, -3026.7, 60, 0, ""},
		{"trainer_architect", 1, 409.6, 6.0, -3013.6, 105, 0, ""},
		{"trainer_armorsmith", 1, 529.9, 6.0, -2987.3, 90, 0, ""},
		{"trainer_chef", 1, 395.2, 6.0, -2947.8, 300, 0, ""},
		{"trainer_combatmedic", 1, 391.3, 6.0, -2992.4, 150, 0, ""},
		{"trainer_creaturehandler", 1, 313.1, 6.0, -3027.7, 120, 0, ""},
		{"trainer_dancer", 1, 409.5, 6.0, -2939.6, 60, 0, ""},
		{"trainer_doctor", 1, 393.5, 6.0, -2953.8, 135, 0, ""},
		{"trainer_droidengineer", 1, 560.5, 6.0, -2993.5, 60, 0, ""},
		{"trainer_imagedesigner", 1, 401.7, 6.0, -2949.4, 315, 0, ""},
		{"trainer_merchant", 1, 385.6, 6.0, -3026.4, 30, 0, ""},
		{"trainer_musician", 1, 305.1, 6.0, -2963.1, 225, 0, ""},
		{"trainer_politician", 1, 334.2, 6.0, -2970.9, 120, 0, ""},
		{"trainer_ranger", 1, 426.6, 6.0, -2963.0, 330, 0, ""},
		{"trainer_tailor", 1, 447.4, 6.0, -2941.2, 285, 0, ""},
		{"trainer_weaponsmith", 1, 407.4, 6.0, -2945.7, 300, 0, ""},
		{"trainer_bioengineer", 1, 506.8, 6.0, -2897.3, 0, 0, ""},
		{"trainer_pistol", 1, 221.2, 6.0, -2961.6, 285, 0, ""},
		{"trainer_rifleman", 1, 397.3, 6.0, -3007.5, 135, 0, ""},
		{"trainer_carbine", 1, 437.7, 6.0, -2903.6, 225, 0, ""},
		{"trainer_1hsword", 1, 324.3, 6.0, -2928.2, 150, 0, ""},
		{"trainer_2hsword", 1, 447.3, 6.0, -3091.1, 240, 0, ""},
		{"trainer_polearm", 1, 504.7, 6.0, -2778.9, 30, 0, ""},
		{"trainer_unarmed", 1, 565.2, 6.0, -2976.7, 75, 0, ""},
		{"trainer_smuggler", 1, 387.8, 6.0, -2940.0, 15, 0, ""},
		{"trainer_bountyhunter", 1, 326.4, 6.0, -3088.9, 345, 0, ""},
		{"trainer_commando", 1, 391.7, 6.0, -2932.7, 90, 0, ""},
		{"trainer_squadleader", 1, 371.2, 6.0, -2856.8, 75, 0, ""},
		{"junk_dealer", 60, 379.0, 6.0, -3016.4, 15, 0, ""},
		-- Nayli Outpost
		{"chandrila_security", 60, -5275.5, 17.5, 244.3, 105, 0, ""},
		{"chandrila_security", 60, -5327.1, 16.9, 273.5, 195, 0, ""},
		{"trainer_artisan", 1, -5281.1, 18.0, 268.5, 300, 0, ""},
		{"trainer_brawler", 1, -5285.2, 17.8, 263.6, 120, 0, ""},
		{"trainer_entertainer", 1, -5305.9, 17.2, 254.8, 105, 0, ""},
		{"trainer_marksman", 1, -5274.2, 18.7, 302.1, 315, 0, ""},
		{"trainer_medic", 1, -5304.6, 17.8, 296.3, 60, 0, ""},
		{"trainer_scout", 1, -5289.0, 17.8, 268.9, 330, 0, ""},
		{"junk_dealer", 60, -5279.2, 17.1, 230.6, 0, 0, ""},
	},
}

registerScreenPlay("ChandrilaScreenPlay", true)

function ChandrilaScreenPlay:start()
	if (isZoneEnabled(self.planet)) then
		self:spawnMobiles()
		self:spawnGcwMobiles()
		self:spawnPatrolMobiles()
		self:spawnStationaryMobiles()
	end
end

function ChandrilaScreenPlay:spawnMobiles()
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
