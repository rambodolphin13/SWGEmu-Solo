-- Written by swg tre finish (resource_depot); body from base object/intangible/data_item/data_geiger_counter.iff

object_intangible_data_item_data_resource_depot_link = object_intangible_data_item_shared_data_resource_depot_link:new {
	objectMenuComponent = "DepotLinkMenuComponent",
	dataObjectComponent = "DepotLinkDataComponent",
}

ObjectTemplates:addTemplate(object_intangible_data_item_data_resource_depot_link, "object/intangible/data_item/data_resource_depot_link.iff")
