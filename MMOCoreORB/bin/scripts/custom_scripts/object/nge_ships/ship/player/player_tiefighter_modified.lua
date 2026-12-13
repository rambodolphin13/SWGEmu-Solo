-- Written by swg tre finish (nge_ships); body from stock player_tiefighter (ships.py: pre-CU stats, slots and components)

object_ship_player_player_tiefighter_modified = object_ship_player_shared_player_tiefighter_modified:new {

	name = "player_tiefighter_modified",
	slideFactor = 1.78,
	chassisHitpoints = 1350,
	chassisMass = 20000,

	containerComponent = "ShipContainerComponent",

	-- FIGHTERSHIP
	gameObjectType = 536870913,
	category = "lightfighter",
	level = 1,

	attributes = {
		{"speedRotationFactorMin", 0.2},
		{"speedRotationFactorOptimal", 0.5},
		{"speedRotationFactorMax", 0.75},
		{"slideDamp", 1.8},
		{"engineAccel", 40},
		{"engineDecel", 50},
		{"engineYawAccel", 500},
		{"enginePitchAccel", 500},
		{"engineRollAccel", 250},
		{"maxSpeed", 0.98},
	},

	reactor = { name = "rct_generic", hitpoints = 293.8558, armor = 293.7918,},
	engine = { name = "eng_novaldex_eventhorizon", hitpoints = 299.4926, armor = 291.9119, speed = 46.92483, pitch = 57.79565, roll = 65.51756, yaw = 39.94093, acceleration = 16.51487, rollRate = 81.69034, pitchRate = 79.91472, deceleration = 14.73175, yawRate = 71.56434,},
	shield_0 = { name = "shd_generic", hitpoints = 294.1006, armor = 299.7027, regen = 0, front = 0, back = 0,},
	armor_0 = { name = "arm_generic", hitpoints = 389.843, armor = 391.1746,},
	armor_1 = { name = "arm_generic", hitpoints = 390.5956, armor = 399.9057,},
	capacitor = { name = "cap_generic", hitpoints = 0, armor = 0, rechargeRate = 46.7646, energy = 794.7725,},
	weapon_0 = { name = "wpn_generic", hitpoints = 191.7255, armor = 190.2055, rate = 0.2780028, drain = 26.71595, maxDamage = 563.3237, shieldEfficiency = 0, minDamage = 491.7242, ammo = 0, ammo_type = 0, armorEfficiency = 0,},
	weapon_1 = { name = "wpn_seinar_concussion_missile_s01", hitpoints = 199.22, armor = 190.3089, rate = 8.864588, drain = 30.89153, maxDamage = 800.2283, shieldEfficiency = 0.7719823, minDamage = 499.0948, ammo = 8, ammo_type = 2, armorEfficiency = 0.5506808,},
	weapon_2 = { name = "wpn_std_countermeasure", hitpoints = 239.3105, armor = 242.0033, rate = 0.09992722, drain = 22.86495, maxDamage = 95.85281, shieldEfficiency = 0, minDamage = 24.41938, ammo = 25, ammo_type = 6, armorEfficiency = 0,},
}

ObjectTemplates:addTemplate(object_ship_player_player_tiefighter_modified, "object/ship/player/player_tiefighter_modified.iff")
