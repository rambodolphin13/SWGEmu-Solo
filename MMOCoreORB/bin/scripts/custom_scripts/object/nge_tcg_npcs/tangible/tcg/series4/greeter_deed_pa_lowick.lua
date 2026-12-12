-- Solo (goal 7, nge_tcg_npcs): TCG greeter terminal: drop it in a room and its greeter comes out beside it

object_tangible_tcg_series4_greeter_deed_pa_lowick = object_tangible_tcg_series4_shared_greeter_deed_pa_lowick:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_greeter_deed_pa_lowick, "object/tangible/tcg/series4/greeter_deed_pa_lowick.iff")
