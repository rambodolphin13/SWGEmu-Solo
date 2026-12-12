-- Solo (goal 7, nge_deeds): NGE drx55 mine = the pre-CU wp_mine_drx55

object_tangible_deed_faction_perk_minefield_mine_drx55 = object_tangible_deed_faction_perk_minefield_shared_mine_drx55:new {
	gameObjectType = 131077, -- MINE
	useCount = 5,

	pointBlankRange = 0,
	pointBlankAccuracy = 0,
	idealRange = 0,
	idealAccuracy = 0,

	maxRange = 32,
	maxRangeAccuracy = 0,

	minDamage = 150,
	maxDamage = 400,

	attackSpeed = 0.5,

	woundsRatio = 25,

	damageType = BLAST,
	armorPiercing = HEAVY,

	area = 8,

	numberExperimentalProperties = {1, 1, 2, 2, 2, 2, 1},
	experimentalProperties = {"XX", "XX", "SR", "UT", "SR", "UT", "SR", "UT", "SR", "UT", "XX"},
	experimentalWeights = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
	experimentalGroupTitles = {"null", "null", "expDamage", "expDamage", "expDamage", "expDamage", "null"},
	experimentalSubGroupTitles = {"null", "null", "mindamage", "maxdamage", "attackspeed", "woundchance", "hitpoints"},
	experimentalMin = {0, 0, 35, 105, 5, 7, 1000},
	experimentalMax = {0, 0, 65, 195, 3, 13, 1000},
	experimentalPrecision = {0, 0, 0, 0, 0, 0, 0},
	experimentalCombineType = {0, 0, 1, 1, 1, 1, 4},
}

ObjectTemplates:addTemplate(object_tangible_deed_faction_perk_minefield_mine_drx55, "object/tangible/deed/faction_perk/minefield/mine_drx55.iff")
