-- World event schedule (GOALS.md goals 4 and 8): which events may start on their own, and when.
-- Plain data, read by WorldEventRunner at every check, so edits need no restart. A copy in
-- bin/world_events/schedule.lua (sent by the DevKit) wins over this one.
--
-- Rules (see DevKit/README.md "World events"):
-- * Nothing starts while `enabled` is false. The kit can still force one listed event for a test.
-- * Checks happen every `checkEveryMinutes` while the server runs; the first one `firstCheckMinutes` after a start.
--   Downtime is never caught up: a stopped server simply had no events (offline-time policy, goal 11).
-- * At most one scheduled event at a time, and at least `minGapMinutes` between the starts of two.
-- * An event is only picked when a player is within `playerWithin` metres of its spot (nobody sees it otherwise).
-- * Per event: `chance` (percent per check), optional `hours = { from, to }` (server local time, may wrap past
--   midnight, `to` not included) and `cooldownMinutes` since that event last started.
-- * Timers live in memory: a restart resets them (and waits `firstCheckMinutes`).
return {
	enabled = false,
	checkEveryMinutes = 15,
	firstCheckMinutes = 15,
	minGapMinutes = 90,
	playerWithin = 1500,
	events = {
		{ name = "tusken_raid_mos_eisley", chance = 25, hours = { 17, 24 }, cooldownMinutes = 360 },
		-- only for the kit's scenario (events/schedule.json forces it); chance 0 means never on its own
		{ name = "test_event", chance = 0 },
	},
}
