-- Solo: Chandrila world spawns (docs/planets/CHANDRILA.md), used by chandrila_regions.lua's world spawner.
-- Adapted from Stardust 3 (AGPL-3.0 Core3 fork, github.com/levarrishawk/Stardust-3, bin/scripts/mobile/spawn/chandrila_world.lua), 2026-12-10.
-- Stardust's bestiary (doc/chandrila_bestiary.md) takes names from Chandrila lore and stock pre-CU art.

chandrila_world = {
	lairSpawns = {
		-- nge_planet_npcs start
		{
			lairTemplateName = "chandrila_black_sun_gang",
			spawnLimit = -1,
			minDifficulty = 14,
			maxDifficulty = 24,
			numberToSpawn = 8,
			weighting = 6,
			size = 25
		},
		-- nge_planet_npcs end
		-- nge_creatures3 start
		{
			lairTemplateName = "chandrila_murra_group",
			spawnLimit = -1,
			minDifficulty = 8,
			maxDifficulty = 12,
			numberToSpawn = 12,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "chandrila_hawk_bat_group",
			spawnLimit = -1,
			minDifficulty = 13,
			maxDifficulty = 17,
			numberToSpawn = 12,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "chandrila_spiketail_blurrg_group",
			spawnLimit = -1,
			minDifficulty = 18,
			maxDifficulty = 22,
			numberToSpawn = 12,
			weighting = 12,
			size = 25
		},
		-- nge_creatures3 end
		{
			lairTemplateName = "chandrila_squall_group",
			spawnLimit = -1,
			minDifficulty = 4,
			maxDifficulty = 8,
			numberToSpawn = 0,
			weighting = 35,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_squall_lair",
			spawnLimit = -1,
			minDifficulty = 4,
			maxDifficulty = 8,
			numberToSpawn = 0,
			weighting = 17,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_fecklen_group",
			spawnLimit = -1,
			minDifficulty = 6,
			maxDifficulty = 10,
			numberToSpawn = 0,
			weighting = 25,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_fecklen_lair",
			spawnLimit = -1,
			minDifficulty = 6,
			maxDifficulty = 10,
			numberToSpawn = 0,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_cairnmog_group",
			spawnLimit = -1,
			minDifficulty = 17,
			maxDifficulty = 21,
			numberToSpawn = 0,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_cairnmog_lair",
			spawnLimit = -1,
			minDifficulty = 17,
			maxDifficulty = 21,
			numberToSpawn = 0,
			weighting = 6,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_ghorla_group",
			spawnLimit = -1,
			minDifficulty = 27,
			maxDifficulty = 31,
			numberToSpawn = 0,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_ghorla_lair",
			spawnLimit = -1,
			minDifficulty = 27,
			maxDifficulty = 31,
			numberToSpawn = 0,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_blackback_group",
			spawnLimit = -1,
			minDifficulty = 12,
			maxDifficulty = 16,
			numberToSpawn = 0,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_blackback_lair",
			spawnLimit = -1,
			minDifficulty = 12,
			maxDifficulty = 16,
			numberToSpawn = 0,
			weighting = 6,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_bulabird_group",
			spawnLimit = -1,
			minDifficulty = 13,
			maxDifficulty = 17,
			numberToSpawn = 0,
			weighting = 20,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_bulabird_lair",
			spawnLimit = -1,
			minDifficulty = 13,
			maxDifficulty = 17,
			numberToSpawn = 0,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_preepnob_group",
			spawnLimit = -1,
			minDifficulty = 19,
			maxDifficulty = 23,
			numberToSpawn = 0,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_preepnob_lair",
			spawnLimit = -1,
			minDifficulty = 19,
			maxDifficulty = 23,
			numberToSpawn = 0,
			weighting = 7,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_silverwing_group",
			spawnLimit = -1,
			minDifficulty = 19,
			maxDifficulty = 23,
			numberToSpawn = 0,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "chandrila_silverwing_lair",
			spawnLimit = -1,
			minDifficulty = 19,
			maxDifficulty = 23,
			numberToSpawn = 0,
			weighting = 4,
			size = 25,
		},
	}
}

addSpawnGroup("chandrila_world", chandrila_world);
