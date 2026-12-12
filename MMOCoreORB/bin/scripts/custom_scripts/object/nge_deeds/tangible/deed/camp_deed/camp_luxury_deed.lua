-- Solo (goal 7, nge_deeds): NGE luxury camp deed = the pre-CU luxury camp kit (same camp, same scout "camp" skill rule)

object_tangible_deed_camp_deed_camp_luxury_deed = object_tangible_deed_camp_deed_shared_camp_luxury_deed:new {
	gameObjectType = 32772, -- CAMPKIT (the NGE deed object is a plain deed)
	templateType = CAMPKIT,
	objectMenuComponent = "CampKitMenuComponent",
	spawnObjectTemplate = "object/building/poi/scout_camp_s5.iff",

	numberExperimentalProperties = {1, 1, 1, 1},
	experimentalProperties = {"XX", "XX", "XX", "XX"},
	experimentalWeights = {1, 1, 1, 1},
	experimentalGroupTitles = {"null", "null", "null", "null"},
	experimentalSubGroupTitles = {"null", "null", "hitpoints", "quality"},
	experimentalMin = {0, 0, 1000, 1},
	experimentalMax = {0, 0, 1000, 100},
	experimentalPrecision = {0, 0, 0, 0},
	experimentalCombineType = {0, 0, 4, 1},
}

ObjectTemplates:addTemplate(object_tangible_deed_camp_deed_camp_luxury_deed, "object/tangible/deed/camp_deed/camp_luxury_deed.iff")
