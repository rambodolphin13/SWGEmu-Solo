-- Solo (goal 7, nge_tcg_npcs): TCG greeter terminal: drop it in a room and its greeter comes out beside it

object_tangible_tcg_series1_greeter_deed_ewok = object_tangible_tcg_series1_shared_greeter_deed_ewok:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series1_greeter_deed_ewok, "object/tangible/tcg/series1/greeter_deed_ewok.iff")
