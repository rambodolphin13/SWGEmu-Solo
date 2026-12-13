-- Solo: Business Terminal (GOALS.md goal 5). Made when a license founds a business; it holds the business's books
-- (BusinessDataComponent) and works only inside its HQ building. Placed like furniture.
object_tangible_business_business_terminal = object_tangible_business_shared_business_terminal:new {
	gameObjectType = 8203,
	objectMenuComponent = "BusinessTerminalMenuComponent",
	dataObjectComponent = "BusinessDataComponent",
}

ObjectTemplates:addTemplate(object_tangible_business_business_terminal, "object/tangible/business/business_terminal.iff")
