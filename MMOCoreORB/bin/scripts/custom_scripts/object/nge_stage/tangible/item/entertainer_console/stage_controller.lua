-- Written by swg tre finish (nge_stage); body from empty (no MTG or like template)

object_tangible_item_entertainer_console_stage_controller = object_tangible_item_entertainer_console_shared_stage_controller:new {
	objectMenuComponent = "SoloStageControllerMenuComponent", -- Solo (goal 7): works the stage machines in its room
}

ObjectTemplates:addTemplate(object_tangible_item_entertainer_console_stage_controller, "object/tangible/item/entertainer_console/stage_controller.iff")
