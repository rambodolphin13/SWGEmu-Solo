-- Written by swg tre finish (nge_ships_pob); body from map object/ship/player/player_decimator.iff

object_ship_player_player_star_destroyer = object_ship_player_shared_player_star_destroyer:new {
	name = "player_star_destroyer",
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

	reactor = { name = "rct_generic", hitpoints = 395.0898, armor = 393.2448,},
	engine = { name = "eng_incom_fusialthrust", hitpoints = 96.26176, armor = 96.47783, speed = 63.61601, pitch = 53.90641, roll = 53.77215, yaw = 20.96006, acceleration = 14.29806, rollRate = 80.7669, pitchRate = 73.72273, deceleration = 13.31472, yawRate = 37.25309,},
	shield_0 = { name = "shd_generic", hitpoints = 383.4029, armor = 490.7114, regen = 2.854131, front = 1576.617, back = 1591.529,},
	armor_0 = { name = "arm_generic", hitpoints = 1092.34, armor = 1052.53,},
	armor_1 = { name = "arm_generic", hitpoints = 1051.848, armor = 1070.727,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 35.51637, energy = 1101.85,},
	booster = { name = "bst_generic", hitpoints = 19.69023, armor = 19.73825, energy = 98.89352, acceleration = 19.44626, speed = 14.42604, energyUsage = 9.96958, rechargeRate = 4.918709,},
	weapon_0 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_2 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_3 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_4 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_5 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_6 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_7 = { name = "wpn_incom_disruptor", hitpoints = 190.0977, armor = 192.0175, rate = 0.3419655, drain = 22.89144, maxDamage = 1468.528, shieldEfficiency = 0, minDamage = 745.0324, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	lots = 4,

	childObjects = {
		-- Pilot station (star_destroyer_2005e3_r53_commandeck, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/shipcontrol_falcon.iff", x = 8.80, z = 453.61, y = 356.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = -2 },
		-- Operations station (star_destroyer_2005e3_r53_commandeck, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/shipoperations_falcon.iff", x = 10.20, z = 453.61, y = 356.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 2 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner2.iff", x = -18.00, z = 453.61, y = 350.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 3 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner3.iff", x = -12.00, z = 453.61, y = 350.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 4 (star_destroyer_2005e3_r52_communications, moved 3.2 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner4.iff", x = -6.00, z = 453.61, y = 353.20, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 5 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner5.iff", x = -18.00, z = 453.61, y = 365.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 6 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner6.iff", x = -12.00, z = 453.61, y = 365.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Gunner seat 7 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/shipcontrol/solo_turret_gunner7.iff", x = -6.00, z = 453.61, y = 365.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = -2 },
		-- Ship permissions terminal (star_destroyer_2005e3_r53_commandeck, wall, moved 1.8 m)
		{ templateFile = "object/tangible/terminal/terminal_pob_ship.iff", x = 15.25, z = 453.61, y = 335.00, ox = 0, oy = 0.707107, oz = 0, ow = -0.707107, cellid = 4, containmentType = -1, componentSlot = -2 },
		-- Escape pod hatch (star_destroyer_2005e3_r53_commandeck, wall, moved 0.1 m)
		{ templateFile = "object/tangible/ship/interior_components/escape_pod_hatch.iff", x = -15.05, z = 453.61, y = 335.00, ox = 0, oy = 0.707107, oz = 0, ow = 0.707107, cellid = 4, containmentType = -1, componentSlot = -2 },
		-- Reactor (star_destroyer_2005e3_r52_communications, moved 0.5 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/reactor_interior.iff", x = -19.58, z = 453.69, y = 370.26, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 0 },
		-- Engine (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/engine_interior.iff", x = -17.00, z = 453.66, y = 370.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 1 },
		-- Shield generator (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/shield_generator_interior.iff", x = -14.00, z = 453.66, y = 370.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 2 },
		-- Capacitor (star_destroyer_2005e3_r52_communications, moved 0.5 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/capacitor_interior.iff", x = -11.45, z = 453.63, y = 369.78, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 6 },
		-- Weapon 0 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -20.00, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 12 },
		-- Weapon 1 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -18.80, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 13 },
		-- Weapon 2 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -17.60, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 14 },
		-- Weapon 3 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -16.40, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 15 },
		-- Weapon 4 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -15.20, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 16 },
		-- Weapon 5 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -14.00, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 17 },
		-- Weapon 6 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -12.80, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 18 },
		-- Weapon 7 (star_destroyer_2005e3_r52_communications, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/ship/interior_components/weapon_interior.iff", x = -11.60, z = 453.61, y = 357.50, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 3, containmentType = -1, componentSlot = 19 },
		-- Loot box (star_destroyer_2005e3_r53_commandeck, moved 0.0 m, clearance 0.4)
		{ templateFile = "object/tangible/container/drum/pob_ship_loot_box.iff", x = 10.00, z = 453.61, y = 330.00, ox = 0, oy = 0.000000, oz = 0, ow = 1.000000, cellid = 4, containmentType = -1, componentSlot = -2 },
		-- Elevator (lower) (star_destroyer_2005e3_r56_elevator05, wall, moved 0.1 m)
		{ templateFile = "object/tangible/terminal/terminal_elevator.iff", x = -16.45, z = 448.61, y = 342.00, ox = 0, oy = 0.707107, oz = 0, ow = -0.707107, cellid = 6, containmentType = -1, componentSlot = -2 },
		-- Elevator (upper) (star_destroyer_2005e3_r56_elevator05, wall, height 453.61)
		{ templateFile = "object/tangible/terminal/terminal_elevator.iff", x = -16.45, z = 453.61, y = 342.00, ox = 0, oy = 0.707107, oz = 0, ow = -0.707107, cellid = 6, containmentType = -1, componentSlot = -2 },
	},

	plasmaConduits = {
		-- Cockpit
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 5.54, z = 3.03, y = -2.09, ox = 0.000000, oy = -0.707107, oz = 0.000000, ow = 0.707107, cellid = 1, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -5.54, z = 3.03, y = -2.09, ox = 0.000000, oy = 0.707107, oz = 0.000000, ow = 0.707107, cellid = 1, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		-- Storage 2
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -6.77, z = -0.17, y = 2.03, ox = 0, oy = 1, oz = 0, ow = 0, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 4.76, z = -0.36, y = -2.06, ox = 0.000000, oy = 0.707107, oz = 0.000000, ow = 0.707107, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 5.64, z = -1.5, y = 5.75, ox = 0.000000, oy = -0.707107, oz = 0.000000, ow = 0.707107, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 6 }, -- Capacitor
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -5.39, z = -1.5, y = 5.93, ox = 0.000000, oy = 0.707107, oz = 0.000000, ow = 0.707107, cellid = 2, containmentType = -1, componentSlot = -1, componentDamageSlot = 6 }, -- Capacitor
		-- Storage3
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 4.46, z = -1.91, y = 16.71, ox = 0.000000, oy = -0.707107, oz = 0.000000, ow = 0.707107, cellid = 3, containmentType = -1, componentSlot = -1, componentDamageSlot = 1 }, -- Engine
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -4.47, z = -1.94, y = 16.72, ox = 0.000000, oy = 0.707107, oz = 0.000000, ow = 0.707107, cellid = 3, containmentType = -1, componentSlot = -1, componentDamageSlot = 0 }, -- Reactor
		-- Lounge
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = -4.1, z = -1.66, y = 22.01, ox = 0.000000, oy = 0.707107, oz = 0.000000, ow = 0.707107, cellid = 4, containmentType = -1, componentSlot = -1, componentDamageSlot = 2 }, -- Shield
		{ templateFile = "object/tangible/ship/interior_components/plasma_conduit_interior.iff", x = 3.47, z = -0.22, y = 27.4, ox = 0.628251, oy = -0.628251, oz = -0.324501, ow = 0.324501, cellid = 4, containmentType = -1, componentSlot = -1, componentDamageSlot = 2 }, -- Shield
	},

	sparkLocations = {
		{cellName = "cockpit",
			{x = 0.76, z = 3.41, y = 5.19},
			{x = 0.01, z = 4.26, y = -7.35},
			{x = -0.46, z = 0.4, y = -5.45},
			{x = -5, z = 2.4, y = -5.29},
			{x = 5, z = 2.4, y = -0.35},
		},
		{cellName = "storage2",
			{x = 6.48, z = -0.11, y = -4.25},
			{x = 4.76, z = -0.36, y = -2.06},
			{x = -1.06, z = -1.9, y = 2.79},
			{x = -3.77, z = -1.68, y = -1.85},
			{x = -9.07, z = -0.93, y = -2.46},
			{x = -7.54, z = -1.5, y = 1.56},
			{x = -4.83, z = -1.9, y = 4.94},
			{x = -4.76, z = -1.9, y = 8.75},
			{x = 4.09, z = -1.9, y = 8.75},
			{x = 5.1, z = -1.9, y = 4.53},
			{x = 3.65, z = -1.68, y = -1.7},
			{x = 7.79, z = -1.5, y = 1.57},
			{x = 7.79, z = -1.5, y = -3.8},
		},
		{cellName = "storage3",
			{x = 8.87, z = 0.3, y = -2.49},
			{x = 0.27, z = -2.57, y = 9.91},
			{x = -4.07, z = -2.57, y = 11.24},
			{x = -3.7, z = -2.57, y = 15.15},
			{x = 3.72, z = -2.57, y = 14.88},
			{x = -0.63, z = -2.57, y = 15.03},
		},
		{cellName = "lounge",
			{x = 4.46, z = -1.91, y = 16.71},
			{x = -4.47, z = -1.94, y = 16.72},
			{x = 2.63, z = -2.86, y = 22.58},
			{x = -2.77, z = -2.86, y = 21.52},
		},
	},

	launchPoints = {
		{cellName = "cockpit",
			{x = 1.4, z = 2.9, y = 3.6},
			{x = -2.1, z = 2.9, y = 3.7},
			{x = 0, z = 0.4, y = -5.3},
		},
		{cellName = "storage2",
			{x = 3.1, z = -1.9, y = 6.6},
		},
		{cellName = "storage3",
			{x = 3, z = -2.6, y = 12.7},
		},
		{cellName = "lounge",
				{x = -2.2, z = -2.9, y = 23.2},
				{x = 0.1, z = -1.9, y = 28.7},
		},
	},
}

ObjectTemplates:addTemplate(object_ship_player_player_star_destroyer, "object/ship/player/player_star_destroyer.iff")
