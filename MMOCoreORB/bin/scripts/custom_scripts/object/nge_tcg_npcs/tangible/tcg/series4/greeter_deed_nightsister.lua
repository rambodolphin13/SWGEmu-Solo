-- Solo (goal 7, nge_tcg_npcs): TCG greeter terminal: drop it in a room and its greeter comes out beside it

object_tangible_tcg_series4_greeter_deed_nightsister = object_tangible_tcg_series4_shared_greeter_deed_nightsister:new {
	groundZoneComponent = "SoloGreeterZoneComponent",
}

ObjectTemplates:addTemplate(object_tangible_tcg_series4_greeter_deed_nightsister, "object/tangible/tcg/series4/greeter_deed_nightsister.iff")
