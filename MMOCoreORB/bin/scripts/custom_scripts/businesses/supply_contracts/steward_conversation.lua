local conversation = ConvoTemplate:new {
	initialScreen = "board",
	templateType = "Lua",
	luaClassHandler = "supplyStewardHandler",
	screens = {}
}

conversation:addScreen(ConvoScreen:new {
	id = "board",
	leftDialog = "",
	customDialogText = "Here are the kitchen orders. Keep your produce out of bags so I can count it.",
	stopConversation = "true",
	options = {}
})

addConversationTemplate("supplyStewardConversation", conversation)
