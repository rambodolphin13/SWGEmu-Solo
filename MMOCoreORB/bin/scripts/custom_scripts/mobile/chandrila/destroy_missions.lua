-- Solo: Chandrila destroy missions (mission terminals look up <zone>_destroy_missions).
-- Adapted from Stardust 3 (AGPL-3.0 Core3 fork, github.com/levarrishawk/Stardust-3, bin/scripts/mobile/spawn/destroy_mission/chandrila_destroy_missions.lua), 2026-12-10.
-- Stardust's bestiary (doc/chandrila_bestiary.md) takes names from Chandrila lore and stock pre-CU art.

chandrila_destroy_missions = {
	minLevelCeiling = 27,

	lairSpawns = {
		{
			lairTemplateName = "chandrila_squall_lair",
			minDifficulty = 4,
			maxDifficulty = 8,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_fecklen_lair",
			minDifficulty = 6,
			maxDifficulty = 10,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_blackback_lair",
			minDifficulty = 12,
			maxDifficulty = 16,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_bulabird_lair",
			minDifficulty = 13,
			maxDifficulty = 17,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_cairnmog_lair",
			minDifficulty = 17,
			maxDifficulty = 21,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_preepnob_lair",
			minDifficulty = 19,
			maxDifficulty = 23,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_silverwing_lair",
			minDifficulty = 19,
			maxDifficulty = 23,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_ghorla_lair",
			minDifficulty = 27,
			maxDifficulty = 31,
			size = 25,
		},
	}
}

addDestroyMissionGroup("chandrila_destroy_missions", chandrila_destroy_missions);
