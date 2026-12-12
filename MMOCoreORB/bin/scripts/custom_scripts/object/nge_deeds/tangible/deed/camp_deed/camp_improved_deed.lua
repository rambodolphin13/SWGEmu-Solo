-- Solo (goal 7, nge_deeds): NGE improved camp deed = the pre-CU improved camp kit (same camp, same scout "camp" skill rule)

object_tangible_deed_camp_deed_camp_improved_deed = object_tangible_deed_camp_deed_shared_camp_improved_deed:new {
	gameObjectType = 32772, -- CAMPKIT (the NGE deed object is a plain deed)
	templateType = CAMPKIT,
	objectMenuComponent = "CampKitMenuComponent",
	spawnObjectTemplate = "object/building/poi/scout_camp_s2.iff",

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

ObjectTemplates:addTemplate(object_tangible_deed_camp_deed_camp_improved_deed, "object/tangible/deed/camp_deed/camp_improved_deed.iff")
