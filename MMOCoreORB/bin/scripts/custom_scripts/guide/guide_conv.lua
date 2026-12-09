-- Solo: the Galactic Guide's conversation (custom_scripts/guide/guide.lua). Loaded from mobile/conversations.lua.
galacticGuideConvoTemplate = ConvoTemplate:new {
	initialScreen = "init",
	templateType = "Lua",
	luaClassHandler = "galacticGuideConvoHandler",
	screens = {}
}

galactic_guide_init = ConvoScreen:new {
	id = "init",
	leftDialog = "",
	customDialogText = "Greetings, traveller. This unit keeps records on everything that is different in this galaxy: companions, the Jawa market, businesses, starships and more. Shall I show you the topics?",
	stopConversation = "false",
	options = {
		{"Show me the topics.", "topics"},
		{"Not now, thank you.", "bye"}
	}
}
galacticGuideConvoTemplate:addScreen(galactic_guide_init)

galactic_guide_topics = ConvoScreen:new {
	id = "topics",
	leftDialog = "",
	customDialogText = "Certainly. Pick any topic; I can mark places in your datapad, too.",
	stopConversation = "true",
	options = {}
}
galacticGuideConvoTemplate:addScreen(galactic_guide_topics)

galactic_guide_bye = ConvoScreen:new {
	id = "bye",
	leftDialog = "",
	customDialogText = "Safe travels. You'll find a guide like me in every starting city's starport.",
	stopConversation = "true",
	options = {}
}
galacticGuideConvoTemplate:addScreen(galactic_guide_bye)

addConversationTemplate("galacticGuideConvoTemplate", galacticGuideConvoTemplate)
