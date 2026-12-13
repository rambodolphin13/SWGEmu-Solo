-- Written by swg tre finish (nge_ships); body from stock player_blacksun_medium_s02 (ships.py: pre-CU stats, slots and components)

object_ship_player_player_blacksun_vaksai_s02 = object_ship_player_shared_player_blacksun_vaksai_s02:new {

	name = "player_blacksun_vaksai_s02",
	slideFactor = 1.81,
	chassisHitpoints = 519,
	chassisMass = 95000,

	containerComponent = "ShipContainerComponent",

	-- FIGHTERSHIP
	gameObjectType = 536870913,
	category = "mediumfighter",
	level = 3,

	attributes = {
		{"speedRotationFactorMin", 0.2},
		{"speedRotationFactorOptimal", 0.4},
		{"speedRotationFactorMax", 0.5},
		{"slideDamp", 1.3},
		{"engineAccel", 25},
		{"engineDecel", 30},
		{"engineYawAccel", 200},
		{"enginePitchAccel", 200},
		{"engineRollAccel", 100},
		{"maxSpeed", 0.95},
	},

	reactor = { name = "rct_generic", hitpoints = 292.3597, armor = 289.2545,},
	engine = { name = "eng_incom_fusialthrust", hitpoints = 95.02632, armor = 97.37484, speed = 54.40914, pitch = 33.22331, roll = 33.01411, yaw = 32.59493, acceleration = 16.70522, rollRate = 58.00322, pitchRate = 58.84709, deceleration = 8.202561, yawRate = 60.46803,},
	shield_0 = { name = "shd_generic", hitpoints = 385.7991, armor = 482.139, regen = 4.797288, front = 290.7639, back = 481.7832,},
	armor_0 = { name = "arm_generic", hitpoints = 286.1625, armor = 293.4482,},
	armor_1 = { name = "arm_generic", hitpoints = 298.4027, armor = 288.8897,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 33.86935, energy = 543.3336,},
	booster = { name = "bst_xwing_booster_s01", hitpoints = 19.56373, armor = 19.69364, energy = 0, acceleration = 0, speed = 0, energyUsage = 0, rechargeRate = 0,},
	weapon_0 = { name = "wpn_incom_disruptor", hitpoints = 194.711, armor = 197.5858, rate = 0.3354039, drain = 22.85619, maxDamage = 241.4807, shieldEfficiency = 0, minDamage = 118.5293, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_incom_disruptor", hitpoints = 190.9026, armor = 199.351, rate = 0.3305117, drain = 23.30432, maxDamage = 238.1044, shieldEfficiency = 0, minDamage = 117.2669, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
}

ObjectTemplates:addTemplate(object_ship_player_player_blacksun_vaksai_s02, "object/ship/player/player_blacksun_vaksai_s02.iff")
