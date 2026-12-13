-- Written by swg tre finish (nge_ships); body from stock player_tieadvanced (ships.py: pre-CU stats, slots and components)

object_ship_player_player_tieadvanced_modified = object_ship_player_shared_player_tieadvanced_modified:new {

	name = "player_tieadvanced_modified",
	slideFactor = 1.82,
	chassisHitpoints = 1462.5,
	chassisMass = 65000,

	containerComponent = "ShipContainerComponent",

	-- FIGHTERSHIP
	gameObjectType = 536870913,
	category = "interceptor",
	level = 4,

	attributes = {
		{"speedRotationFactorMin", 0.05},
		{"speedRotationFactorOptimal", 0.8},
		{"speedRotationFactorMax", 0.8},
		{"slideDamp", 1.7},
		{"engineAccel", 40},
		{"engineDecel", 60},
		{"engineYawAccel", 300},
		{"enginePitchAccel", 300},
		{"engineRollAccel", 150},
		{"maxSpeed", 1},
	},

	reactor = { name = "rct_generic", hitpoints = 294.2302, armor = 287.5432,},
	engine = { name = "eng_novaldex_eventhorizon", hitpoints = 294.3204, armor = 288.2111, speed = 51.82899, pitch = 55.80734, roll = 58.94701, yaw = 41.16174, acceleration = 20.90797, rollRate = 82.30802, pitchRate = 68.94418, deceleration = 14.18084, yawRate = 56.31701,},
	shield_0 = { name = "shd_generic", hitpoints = 293.7551, armor = 297.3301, regen = 5.963708, front = 972.2947, back = 981.0896,},
	armor_0 = { name = "arm_generic", hitpoints = 396.66, armor = 385.0567,},
	armor_1 = { name = "arm_generic", hitpoints = 388.2775, armor = 399.6975,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 41.92297, energy = 1071.557,},
	booster = { name = "bst_generic", hitpoints = 19.43983, armor = 19.12926, energy = 97.1799, acceleration = 19.27003, speed = 14.58291, energyUsage = 9.821065, rechargeRate = 4.877397,},
	weapon_0 = { name = "wpn_tieadvanced_blaster", hitpoints = 193.3158, armor = 198.8849, rate = 0.3547659, drain = 21.87364, maxDamage = 588.3181, shieldEfficiency = 0, minDamage = 457.5086, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_sienar_heatseeker_missile_s01", hitpoints = 198.7069, armor = 197.4441, rate = 12.01178, drain = 69.76207, maxDamage = 1363.26, shieldEfficiency = 0.5815977, minDamage = 718.3189, ammo = 16, ammo_type = 4, armorEfficiency = 0.417339,},
	weapon_2 = { name = "wpn_std_countermeasure", hitpoints = 245.509, armor = 245.3485, rate = 9.876356, drain = 23.4104, maxDamage = 95.39288, shieldEfficiency = 0, minDamage = 24.29316, ammo = 25, ammo_type = 6, armorEfficiency = 0,},
}

ObjectTemplates:addTemplate(object_ship_player_player_tieadvanced_modified, "object/ship/player/player_tieadvanced_modified.iff")
