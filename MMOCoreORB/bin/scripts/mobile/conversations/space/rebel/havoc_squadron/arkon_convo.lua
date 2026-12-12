arkon_convo = ConvoTemplate:new {
	initialScreen = "",
	templateType = "Lua",
	luaClassHandler = "arkonConvoHandler",
	screens = {}
}

local stf = "@conversation/corellia_rebel_tier4:"
local function screen(id, line, options)
	arkon_convo:addScreen(ConvoScreen:new {
		id = id,
		leftDialog = stf .. line,
		stopConversation = options and "false" or "true",
		options = options or {}
	})
end

screen("not_rebel", "s_4f44d41d")
screen("not_havoc", "s_84c908b8")
screen("not_ready", "s_c73f5fdb")
screen("negative_faction", "s_ee83a0c2")
screen("has_mission", "s_4f755af2")
screen("mission_complete", "s_5d976742")
screen("later", "s_3bfd507c")

screen("briefing", "s_71f899d5", {
	{stf .. "s_6318beeb", "miners"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("miners", "s_d98a6441", {
	{stf .. "s_4dd9a7b9", "hold_position"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("hold_position", "s_526ce515", {
	{stf .. "s_410d920c", "accept_quest1"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("accept_quest1", "s_fed79efe")

addConversationTemplate("arkon_convo", arkon_convo)
