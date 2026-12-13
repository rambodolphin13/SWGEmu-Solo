-- Living World settings (docs/living-world/LAYER-1-SPEC.md, section 11). Changes need a restart.

LivingWorldConfig = {
	enabled = false, -- Retired scheduled residents. Player characters log in independently.
	cities = { "mos_eisley" },

	scheduleMode = "clock",   -- clock (the server's local time), off (everyone online)
	clockOffsetHours = 0,     -- testing aid: shift the schedule clock

	maxLive = 40,             -- live residents at once, all venues together
	tickSeconds = 30,
	wakeGraceSeconds = 120,   -- a venue stays awake this long after the last player leaves

	chatRate = 1.0,           -- 0: replies only, 1: normal, 3: chatty
	replies = true,           -- answer the player's spatial chat
	memory = true,            -- greetings that remember you
	replyRange = 15,          -- metres
	debug = false,            -- log plans and spawns with the [LivingWorld] prefix

	dances = { "popular", "rhythmic", "basic", "exotic", "lyrical" },
	songs = { "starwars1", "starwars2", "starwars3", "folk", "ballad", "jazz" },
	instruments = { "slitherhorn", "nalargon" },  -- the two the server can give an NPC
}
