-- Solo (goal 7, nge_tcg_npcs): TCG greeter terminal: drop it in a room and its greeter comes out beside it

object_tangible_tcg_series3_greeter_deed_battle_droid = object_tangible_tcg_series3_shared_greeter_deed_battle_droid:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series3_greeter_deed_battle_droid, "object/tangible/tcg/series3/greeter_deed_battle_droid.iff")
