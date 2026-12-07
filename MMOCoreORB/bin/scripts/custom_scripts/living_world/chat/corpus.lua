-- Living World chat lines (docs/living-world/LAYER-1-SPEC.md, section 7). intent -> style -> lines.
-- "any" is used when a style has no lines for that intent. Placeholders: {player}, {city}, {name} (the speaker).
-- Styles: lowercase_chatty, proper, terse, roleplayer, l33t, grumpy_vet.

LivingWorldChat = {
	greet_new = {
		lowercase_chatty = { "hey there {player}", "oh hi! first time in here?", "heya, welcome in", "hi hi {player} :)",
			"ooh new face, hey", "welcome to the cantina, grab a drink", "hey {player}, pull up a stool" },
		proper = { "Good evening.", "Welcome, traveller.", "Hello there, {player}.", "Greetings. First time in {city}?",
			"Welcome to the cantina." },
		terse = { "hey", "yo", "sup", "hi", "o/" },
		roleplayer = { "*nods at the newcomer*", "Another sandblasted traveller. Welcome.", "*raises a glass to {player}*",
			"Mind the Rodians, friend. Welcome to Mos Eisley." },
		l33t = { "h3y {player}", "yo n00b j/k welcome", "sup sup" },
		grumpy_vet = { "another new guy", "welcome to tatooine, it only gets sandier", "hi. don't touch the jukebox",
			"oh look, fresh meat" },
		any = { "hey {player}", "welcome in" },
	},

	greet_known = {
		lowercase_chatty = { "{player}!! you're back", "hey {player}, good to see you again", "omg {player} hi again",
			"back for more? lol", "heyyy {player}" },
		proper = { "Welcome back, {player}.", "Good to see you again, {player}.", "{player}. Back so soon?" },
		terse = { "wb", "wb {player}", "o/ {player}", "hey again" },
		roleplayer = { "*waves at {player}* The usual?", "Ah, {player}. The suns haven't killed you yet.",
			"*slides a drink toward {player}*" },
		l33t = { "wb {player}!!1", "{player} r0x, wb" },
		grumpy_vet = { "oh it's you again", "{player}. still alive i see", "wb. still haven't fixed that cooldown bug" },
		any = { "wb {player}", "hey {player}" },
	},

	greet_long = {
		lowercase_chatty = { "{player}!! haven't seen you in ages", "omg where have you BEEN {player}",
			"{player}! thought you quit lol" },
		proper = { "{player}, it has been a long while.", "Welcome back, {player}. It's been some time." },
		terse = { "long time {player}", "wb, been a while" },
		roleplayer = { "*squints* {player}? Thought the sarlacc got you." },
		grumpy_vet = { "look who finally logged in", "{player}. thought you went to that other game" },
		any = { "long time no see {player}" },
	},

	idle_cantina = {
		lowercase_chatty = { "anyone know where to find good bone armor", "this song again lol", "i love this place",
			"so who's going to the krayt hunt later", "brb getting food irl",
			"the band never takes a break huh", "lol that bith keeps looking at me", "anyone headed to naboo?",
			"ugh i need a mind buff so bad", "it's packed tonight", "anyone selling a speederbike?" },
		proper = { "A busy night.", "Has anyone seen the bounty board today?", "The music is rather good tonight.",
			"I need to return to Coronet soon.", "Does anyone know a reliable armorsmith?", "Quite warm, even in here." },
		terse = { "afk 5", "back", "lag", "ty", "lol", "brb", "nice", "k" },
		roleplayer = { "*sips her drink quietly*", "*watches the door*", "Too many Imperials in town today.",
			"*hums along with the band*", "I heard a Jawa sold a working droid. Imagine that.",
			"*leans on the bar, counting credits*" },
		l33t = { "this place is teh pwn", "who wants to duel lol", "brb lewt" },
		grumpy_vet = { "remember when this place had a working bartender", "the old buff system was better",
			"crafting used to mean something", "another patch, another nerf", "back in my day we walked to Anchorhead",
			"this server's been up how long now? impressive" },
		any = { "busy tonight", "nice music" },
	},

	idle_starport = {
		lowercase_chatty = { "shuttle's late again lol", "anyone going to theed?", "finally off this sandball",
			"ugh the ticket droid ate my credits", "where does this one go again" },
		proper = { "The shuttle to Bestine leaves shortly.", "Has the Naboo shuttle arrived yet?", "I'm due in Coronet tonight." },
		terse = { "waiting", "shuttle?", "omw", "late" },
		roleplayer = { "*checks the departure board*", "*clutches her travel bag*", "Space travel always makes me queasy." },
		grumpy_vet = { "shuttles used to be on time", "you'd think by now they'd fix the timetable" },
		any = { "waiting for the shuttle" },
	},

	wts_call = {
		lowercase_chatty = { "selling composite armor, check my vendor!", "wts weapons, cheap, pst",
			"got resources for sale, ask me", "selling clothes! all colours" },
		proper = { "Fine armour for sale. Ask for prices.", "Crafting orders taken. Fair rates." },
		terse = { "wts armor pst", "wts weap", "selling" },
		roleplayer = { "*calls out* Quality goods! Best in Mos Eisley!" },
		grumpy_vet = { "selling armor, no lowballs", "wts, real prices, not bazaar junk" },
		any = { "selling stuff, ask me" },
	},

	lf_buff = {
		lowercase_chatty = { "anyone dancing? need a mind buff", "lf dancer pls", "any musicians around? need buffs" },
		proper = { "Is there an entertainer available?", "I'm looking for a buff, if anyone performs." },
		terse = { "lf buff", "lf dancer", "need buff" },
		grumpy_vet = { "where are all the dancers tonight" },
		any = { "lf buff" },
	},

	reply_hi = {
		lowercase_chatty = { "hiii", "hey {player}!", "oh hey", "hi :)", "heya" },
		proper = { "Hello, {player}.", "Good evening to you.", "Greetings." },
		terse = { "hi", "yo", "hey", "o/" },
		roleplayer = { "*nods* Evening.", "*tips hat*" },
		l33t = { "h1", "yo yo" },
		grumpy_vet = { "hi", "yeah hi", "mm hello" },
		any = { "hey" },
	},

	reply_thanks = {
		lowercase_chatty = { "np!", "anytime :)", "no prob", "you're welcome!" },
		proper = { "You're welcome.", "My pleasure." },
		terse = { "np", "yw", "k" },
		roleplayer = { "*waves it off* Think nothing of it." },
		grumpy_vet = { "sure", "yeah yeah" },
		any = { "np" },
	},

	reply_question = {
		lowercase_chatty = { "hmm not sure tbh", "i think so? maybe ask at the bazaar", "no idea lol", "ask a vet, i'm new-ish",
			"i heard it's near the starport" },
		proper = { "I'm afraid I don't know.", "Perhaps try the bazaar terminals.", "I couldn't say, sorry." },
		terse = { "dunno", "no idea", "maybe", "idk" },
		roleplayer = { "*shrugs* The Jawas might know.", "Information costs credits, friend." },
		l33t = { "idk lol", "ask google... wait" },
		grumpy_vet = { "it was in the patch notes", "read the forums", "no clue, they changed it again" },
		any = { "not sure" },
	},

	reply_selling = {
		lowercase_chatty = { "ooh what are you selling?", "pst me prices", "maybe! what you got" },
		proper = { "What are you offering?", "I may be interested. Prices?" },
		terse = { "price?", "pst", "no ty" },
		grumpy_vet = { "not paying bazaar prices", "if it's not exceptional, no" },
		any = { "what you got?" },
	},

	reply_lf = {
		lowercase_chatty = { "i can't, sorry!", "try the dance floor, someone's always there", "not me lol" },
		proper = { "I'm afraid I can't help.", "Try the dancers on the stage." },
		terse = { "no", "cant", "nope" },
		grumpy_vet = { "dancers are over there", "ask the AFK dancer, she never leaves" },
		any = { "can't help, sorry" },
	},

	reply_bot = {
		lowercase_chatty = { "lol no", "a bot?? rude", "beep boop... jk", "i'm just tired ok", "do bots say lol? lol" },
		proper = { "I assure you, I'm quite real.", "What an odd question.", "I am not a droid, if that's what you mean." },
		terse = { "no", "lol", "nope" },
		roleplayer = { "*looks offended* Do I look like a protocol droid?", "Droids aren't served here." },
		l33t = { "n0 u", "bot? u r a b0t" },
		grumpy_vet = { "i've been playing since launch, pal", "yeah i'm a bot, that's why i've got 3 alts. no." },
		any = { "lol no" },
	},

	reply_unknown = {
		lowercase_chatty = { "lol", "haha", "true", "omg same", "ya" },
		proper = { "Indeed.", "Quite.", "I see." },
		terse = { "k", "lol", "mhm", "ok" },
		roleplayer = { "*nods slowly*", "*raises an eyebrow*" },
		l33t = { "lolol", "rofl" },
		grumpy_vet = { "sure", "whatever you say", "mhm" },
		any = { "heh" },
	},

	-- progression moments (spec 4.3): {prof} is the resident's profession, {level} its new level; in grats {player}
	-- is the resident being congratulated
	brag_master = {
		lowercase_chatty = { "omg i finally hit master {prof}!!", "MASTER {prof} :D :D", "my {prof} finally hit master!!" },
		proper = { "I have finally mastered {prof}.", "Master {prof}, at long last." },
		terse = { "master {prof}. finally", "4096 xp later... master {prof}" },
		roleplayer = { "*grins* The guild finally named me a master {prof}.", "*raises a glass* To mastery!" },
		l33t = { "MASTER {prof} W00T", "m4st3r {prof} ftw" },
		grumpy_vet = { "master {prof}. took long enough with these xp rates", "finally master {prof}. now what" },
		any = { "just hit master {prof}!" },
	},

	brag_progress = {
		lowercase_chatty = { "just hit {level} on my {prof} :)", "ding {level}!", "{level} {prof} yay" },
		proper = { "I have reached level {level} as a {prof}.", "Level {level}. Progress." },
		terse = { "ding", "ding {level}", "{level}" },
		roleplayer = { "*stretches* The {prof} trade is coming along." },
		l33t = { "DING {level}!!1" },
		grumpy_vet = { "{level}. halfway to being useful", "ding. {level}. whatever" },
		any = { "ding {level}" },
	},

	grats = {
		lowercase_chatty = { "grats!!", "gratz {player}!", "omg grats :D", "wooo grats" },
		proper = { "Congratulations.", "Well done, {player}." },
		terse = { "gz", "grats", "gj" },
		roleplayer = { "*applauds*", "*raises a glass to {player}*" },
		l33t = { "gz gz", "GRATZ" },
		grumpy_vet = { "grats. now go buff me", "about time. grats" },
		any = { "grats" },
	},

	farewell = {
		lowercase_chatty = { "gotta go, cya all!", "bed time, night all", "logging, byeee" },
		proper = { "Goodnight, everyone.", "I must be going." },
		terse = { "gn", "cya", "bye" },
		roleplayer = { "*finishes her drink and heads for the door*" },
		grumpy_vet = { "logging. same time tomorrow" },
		any = { "cya" },
	},
}

function LivingWorldChat.lines(intent, style)
	local byStyle = LivingWorldChat[intent]

	if (byStyle == nil) then
		return nil
	end

	local lines = byStyle[style]

	if (lines == nil or #lines == 0) then
		lines = byStyle.any
	end

	return lines
end

function LivingWorldChat.fill(text, values)
	return (string.gsub(text, "{(%w+)}", function(k)
		return values[k] or ""
	end))
end
