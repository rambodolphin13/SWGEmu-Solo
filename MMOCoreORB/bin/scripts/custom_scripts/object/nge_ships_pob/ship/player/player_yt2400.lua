-- Written by swg tre finish (nge_ships_pob); body from map object/ship/player/player_yt1300.iff

object_ship_player_player_yt2400 = object_ship_player_shared_player_yt2400:new {
	name = "player_yt2400",
	slideFactor = 1.85,
	chassisHitpoints = 5000,
	chassisMass = 5000000,

	containerComponent = "PobShipContainerComponent",

	-- POBSHIP
	gameObjectType = 536870917,
	category = "pob",
	level = 5,

	attributes = {
		{"speedRotationFactorMin", 0.2},
		{"speedRotationFactorOptimal", 0.3},
		{"speedRotationFactorMax", 0.3},
		{"slideDamp", 1.2},
		{"engineAccel", 5},
		{"engineDecel", 5},
		{"engineYawAccel", 50},
		{"enginePitchAccel", 50},
		{"engineRollAccel", 37.5},
		{"maxSpeed", 0.8},
	},

	reactor = { name = "rct_generic", hitpoints = 391.9558, armor = 381.4522,},
	engine = { name = "eng_incom_fusialthrust", hitpoints = 96.82562, armor = 98.25301, speed = 63.97898, pitch = 52.14573, roll = 52.79561, yaw = 20.14787, acceleration = 14.34252, rollRate = 81.50523, pitchRate = 74.24856, deceleration = 13.13524, yawRate = 36.47185,},
	shield_0 = { name = "shd_generic", hitpoints = 396.4766, armor = 477.7777, regen = 2.886155, front = 1573.84, back = 1576.103,},
	armor_0 = { name = "arm_generic", hitpoints = 1050.284, armor = 1075.379,},
	armor_1 = { name = "arm_generic", hitpoints = 1065.105, armor = 1082.513,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 35.81905, energy = 1104.78,},
	booster = { name = "bst_generic", hitpoints = 19.69748, armor = 19.60778, energy = 99.83335, acceleration = 19.59531, speed = 14.5217, energyUsage = 9.508913, rechargeRate = 4.955956,},
	weapon_0 = { name = "wpn_incom_disruptor", hitpoints = 195.9011, armor = 190.4336, rate = 0.3411672, drain = 23.1761, maxDamage = 1473.524, shieldEfficiency = 0, minDamage = 723.5058, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_incom_disruptor", hitpoints = 193.3382, armor = 194.2152, rate = 0.3371132, drain = 23.31378, maxDamage = 966.0139, shieldEfficiency = 0, minDamage = 597.9089, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_2 = { name = "wpn_xwing_missile_s01", hitpoints = 19.89749, armor = 19.02803, rate = 5.740155, drain = 23.16122, maxDamage = 22.6369, shieldEfficiency = 0, minDamage = 22.91667, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_3 = { name = "wpn_std_countermeasure", hitpoints = 19.2737, armor = 19.12519, rate = 0.3286487, drain = 23.17929, maxDamage = 22.90508, shieldEfficiency = 0, minDamage = 23.23277, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	lots = 4,

	childObjects = {
		-- Pilot station (yt2400_r1_bridge, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/shipcontrol_falcon.iff", x = 24.40, z = -0.12, y = 13.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 1, containmentType = -1, componentSlot = -2 },
		-- Operations station (yt2400_r1_bridge, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/shipoperations_falcon.iff", x = 25.70, z = -0.12, y = 13.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 1, containmentType = -1, componentSlot = -2 },
		-- Ship permissions terminal (yt2400_r2_hall1, wall, moved 0.0 m)
		{ templateFile = "object/tangible/terminal/terminal_pob_ship.iff", x = 26.05, z = 0.01, y = 2.00, ox = 0, oy = 0.707107, oz = 0, ow = -0.707107, cellid = 2, containmentType = -1, componentSlot = -2 },
		-- Escape pod hatch (yt2400_r2_hall1, wall, moved 0.0 m)
		{ templateFile = "object/tangible/ship/interior_components/escape_pod_hatch.iff", x = 23.95, z = 0.01, y = -5.00, ox = 0, oy = 0.707107, oz = 0, ow = 0.707107, cellid = 2, containmentType = -1, componentSlot = -2 },
		-- Turret control (upper, lower) (yt2400_r7_cargo2, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/turretcontrol_falcon.iff", x = -4.30, z = -0.17, y = 8.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 7, containmentType = -1, componentSlot = -2 },
		-- Reactor (yt2400_r4_engineering, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/reactor_interior.iff", x = -4.50, z = 0.00, y = -9.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = 0 },
		-- Engine (yt2400_r4_engineering, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/engine_interior.iff", x = -1.50, z = 0.00, y = -9.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = 1 },
		-- Shield generator (yt2400_r4_engineering, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/shield_generator_interior.iff", x = 1.50, z = 0.00, y = -9.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = 2 },
		-- Capacitor (yt2400_r4_engineering, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/capacitor_interior.iff", x = 4.50, z = 0.00, y = -9.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = 6 },
		-- Weapon 0 (yt2400_r6_cargo1, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = 9.50, z = -0.17, y = 7.60, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 6, containmentType = -1, componentSlot = 12 },
		-- Weapon 1 (yt2400_r6_cargo1, moved 0.1 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = 10.61, z = -0.17, y = 7.55, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 6, containmentType = -1, componentSlot = 13 },
		-- Loot box (yt2400_r6_cargo1, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/container/drum/pob_ship_loot_box.iff", x = 3.00, z = -0.17, y = 8.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 6, containmentType = -1, componentSlot = -2 },
	},

	plasmaConduits = {
		-- Cockpit
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 10.94, z = 0.52, y = 10.51, ox = 0, oy = 0.707106, oz = 0, ow = 0.707106, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 14.86, z = 0.52, y = 10.62, ox = 0, oy = -0.707106, oz = 0, ow = 0.707106, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
		-- Lounge
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 3.33, z = -0.01, y = 2.84, ox = 0, oy = 0, oz = 0, ow = 1, cellid = 3, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -2.57, z = -1.03, y = 13.45, ox = 1, oy = 0, oz = 0, ow = 0, cellid = 3, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -0.12, z = -1.03, y = 13.46, ox = 1, oy = 0, oz = 0, ow = 0, cellid = 3, containmentType = -1, componentSlot = -1, componentDamageSlot = 2 }, -- Shield
		-- Hall 4
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -6.43, z = 1.63, y = -0.02, ox = 0, oy = -0.707106, oz = 0, ow = 0.707106, cellid = 4, containmentType = -1, componentSlot = -1, componentDamageSlot = 6 }, -- Capacitor
		-- Storage 5
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -2.1, z = -0.34, y = -7.17, ox = 0, oy = 0, oz = 0, ow = 1, cellid = 5, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		-- Storage6
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 2.04, z = -0.4, y = -7.1, ox = 0, oy = 0, oz = 0, ow = 1, cellid = 6, containmentType = -1, componentSlot = -1, componentDamageSlot = 6 }, -- Capacitor
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 3.51, z = 0.61, y = -2, ox = 1, oy = 0, oz = 0, ow = 0, cellid = 6, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
	},

	sparkLocations = {
		{cellName = "hall1",
			{x = 5.095, z = -1.6, y = 7.27},
			{x = 11.53, z = -0.8, y = 6.73},
			{x = 11.69, z = -1.6, y = 0.25},
			{x = 8.31, z = -1.6, y = 2.85},
			{x = 7.0, z = -1.6, y = 5.55},
			{x = 11.53, z = -1.6, y = 0.36},
		},
		{cellName = "cockpit",
			{x = 11.72, z = 0.14, y = 11.14},
			{x = 14.17, z = 0.14, y = 11.61},
			{x = 12.81, z = 0.14, y = 13.37},
			{x = 12.9, z = -0.3, y = 9.951},
		},
		{cellName = "lounge",
			{x = -2.88, z = -1.85, y = 7.67},
			{x = -1.62, z = -1.85, y = 4.25},
			{x = 2.78, z = -1.84, y = 4.26},
			{x = -0.070, z = -1.85, y = 11.25},
			{x = 0.52, z = -1.8, y = 8.48},
		},
		{cellName = "hall4",
			{x = -6.14, z = -1.6, y = 6.84},
			{x = -8.01, z = -1.6, y = 4.88},
			{x = -8.96, z = -1.6, y = -0.088},
			{x = -8.80, z = -1.6, y = 0.975},
			{x = -6.14, z = -1.6, y = 6.84},
		},
		{cellName = "storage5",
			{x = -7.64, z = -1.7, y = -1.96},
			{x = -9.09, z = -1.7, y = -4.60},
			{x = -4.37, z = -1.7, y = -9.76},
			{x = -2, z = -1.7, y = -3.38},
			{x = -8.2, z = -1.7, y = -6.53},
		},
		{cellName = "storage6",
			{x = 4.54, z = -1.7, y = -9.45},
			{x = 6.20, z = -1.7, y = 6.20},
			{x = 4.21, z = -1.7, y = -2.93},
			{x = 8.0, z = -1.7, y = -6.77},
		},
	},

	launchPoints = {
		{cellName = "hall1",
			{x = 12.25, z  = -1.6, y = 0},
			{x = 10.39, z  = -1.6, y = 0},
			{x = 8.3, z  = -1.6, y = 0},
		},
		{cellName = "cockpit",
			{x = 13.43, z  = 0.14, y = 12.88},
		},
		{cellName = "lounge",
			{x = 2.63, z  = -1.85, y = 9.01},
			{x = 2.15, z  = -1.85, y = 7.77},
			{x = 0.48, z  = -1.85, y = 7.83},
			{x = -1.19, z  = -1.85, y = 6.76},
			{x = -1.48, z  = -1.85, y = 9.67},
		},
		{cellName = "storage5",
			{x = -4.36, z  = -1.7, y = -4.78},
			{x = -6.96, z  = -1.7, y = -3.28},
			{x = -9.37, z  = -1.7, y = -4.52},
		},
		{cellName = "storage6",
			{x = 8.48, z  = -1.7, y = -2.17},
			{x = 3.51, z  = -1.7, y = -4.61},
			{x = 8.19, z  = -1.7, y = -6.55},
		},
	},
}

ObjectTemplates:addTemplate(object_ship_player_player_yt2400, "object/ship/player/player_yt2400.iff")
