-- Solo (goal 7, nge_tcg_npcs): TCG greeter terminal: drop it in a room and its greeter comes out beside it

object_tangible_tcg_series5_greeter_deed_senate_guard = object_tangible_tcg_series5_shared_greeter_deed_senate_guard:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series5_greeter_deed_senate_guard, "object/tangible/tcg/series5/greeter_deed_senate_guard.iff")
