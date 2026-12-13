-- Written by swg tre finish (nge_ships); body from stock player_ywing (ships.py: pre-CU stats, slots and components)

object_ship_player_player_arc170 = object_ship_player_shared_player_arc170:new {

	name = "player_arc170",
	slideFactor = 1.85,
	chassisHitpoints = 1942,
	chassisMass = 150000,

	containerComponent = "ShipContainerComponent",

	-- SHIPMULTIPASSENGER
	gameObjectType = 536870918,
	category = "mediumfighter",
	level = 1,

	attributes = {
		{"speedRotationFactorMin", 0.1},
		{"speedRotationFactorOptimal", 0.3},
		{"speedRotationFactorMax", 0.5},
		{"slideDamp", 1.2},
		{"engineAccel", 15},
		{"engineDecel", 25},
		{"engineYawAccel", 80},
		{"enginePitchAccel", 80},
		{"engineRollAccel", 40},
		{"maxSpeed", 0.85},
	},

	reactor = { name = "rct_generic", hitpoints = 391.301, armor = 395.5459,},
	engine = { name = "eng_incom_fusialthrust", hitpoints = 95.1216, armor = 98.82816, speed = 33.94477, pitch = 29.14914, roll = 46.04024, yaw = 36.51349, acceleration = 12.86286, rollRate = 71.91398, pitchRate = 40.69682, deceleration = 10.73087, yawRate = 60.91904,},
	shield_0 = { name = "shd_generic", hitpoints = 387.716, armor = 478.333, regen = 2.9559, front = 1226.369, back = 1208.254,},
	armor_0 = { name = "arm_generic", hitpoints = 1084.257, armor = 1050.654,},
	armor_1 = { name = "arm_generic", hitpoints = 1084.771, armor = 1065.881,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 42.08575, energy = 1302.091,},
	booster = { name = "bst_generic", hitpoints = 19.20536, armor = 19.4511, energy = 98.32303, acceleration = 19.88879, speed = 14.91796, energyUsage = 9.789608, rechargeRate = 4.757387,},
	weapon_0 = { name = "wpn_incom_disruptor", hitpoints = 195.4548, armor = 198.3018, rate = 0.3431529, drain = 22.86427, maxDamage = 801.0384, shieldEfficiency = 0, minDamage = 605.5146, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_incom_disruptor", hitpoints = 190.9953, armor = 197.2816, rate = 15.52149, drain = 82.60093, maxDamage = 1862.454, shieldEfficiency = 0.4766501, minDamage = 312.614, ammo = 24, ammo_type = 5, armorEfficiency = 0.7733029,},
	weapon_2 = { name = "wpn_seinar_concussion_missile_s01", hitpoints = 19.54943, armor = 19.33636, rate = 0.3314228, drain = 23.01111, maxDamage = 22.5608, shieldEfficiency = 0, minDamage = 22.85924, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_3 = { name = "wpn_std_countermeasure", hitpoints = 239.9798, armor = 239.9064, rate = 0.09811106, drain = 23.0503, maxDamage = 96.10748, shieldEfficiency = 0, minDamage = 24.39878, ammo = 25, ammo_type = 6, armorEfficiency = 0,},
}

ObjectTemplates:addTemplate(object_ship_player_player_arc170, "object/ship/player/player_arc170.iff")
