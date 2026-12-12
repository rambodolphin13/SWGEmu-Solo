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

screen("briefing2", "s_d16ee99f", {
	{stf .. "s_37e345fe", "inquisitor"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("inquisitor", "s_9a01b8f2", {
	{stf .. "s_410d920c", "accept_quest2"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("accept_quest2", "s_13835aab")

screen("briefing3", "s_ccac6a71", {
	{stf .. "s_410d920c", "accept_quest3"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("accept_quest3", "s_fed79efe")

screen("briefing4", "s_b607bb2e", {
	{stf .. "s_d1be90a9", "freighter_route"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("freighter_route", "s_31fd5acf", {
	{stf .. "s_e42b260e", "accept_quest4"},
	{stf .. "s_f48fdfbd", "later"}
})
screen("accept_quest4", "s_d8209030")

-- The handler adds only the skills the pilot can learn and afford.
screen("training", "s_8907c99", {})
for _, line in ipairs({"starships", "weapons", "procedures", "droid"}) do
	screen("train_" .. line, "s_62c873d4")
end

screen("duties", "s_f0743f82", {
	{stf .. "s_d9116b4d", "accept_duty1"},
	{stf .. "s_9943289", "accept_duty2"},
	{stf .. "s_8450d7db", "accept_duty3"},
	{stf .. "s_647ad2bc", "accept_duty4"},
	{stf .. "s_3c546115", "later"}
})
screen("accept_duty1", "s_fed79efe")
screen("accept_duty2", "s_835acc11")
screen("accept_duty3", "s_b0d064ef")
screen("accept_duty4", "s_d8209030")

screen("transfer", "s_b6b4b241", {
	{stf .. "s_bcc6b959", "report_burke"},
	{stf .. "s_bbe3529b", "about_burke"}
})
screen("about_burke", "s_bcbc9230", {
	{stf .. "s_bcc6b959", "report_burke"}
})
screen("report_burke", "s_cb25bcd4")

addConversationTemplate("arkon_convo", arkon_convo)
