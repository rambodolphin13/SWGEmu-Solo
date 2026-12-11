-- Solo: Nal Hutta (docs/planets/NAL-HUTTA.md). Adapted from Stardust 3 (AGPL-3.0, github: Stardust Core3 fork,
-- bin/scripts/mobile/spawn/hutta_world.lua); changes: dropped the Dantooine force-sensitive lairs (levels 75-119), the dragonsnake (level 215), the xuuva (level 100) and the chemilizard (broken stats, missing look).

hutta_world = {

	lairSpawns = {
		{
			lairTemplateName = "hutta_anooba_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_akk_dog_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_whirlbat_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_navora_frog_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_slime_pod_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_marsh_spider_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_bog_rodent_pack",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_anooba_lair",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 6,
			size = 30
		},
		{
			lairTemplateName = "hutta_akk_dog_lair",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 6,
			size = 30
		},
		{
			lairTemplateName = "hutta_whirlbat_lair",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 6,
			size = 30
		},
		{
			lairTemplateName = "hutta_navora_frog_lair",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 6,
			size = 30
		},
		{
			lairTemplateName = "hutta_pirate_patrol",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_spice_smuggler_patrol",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_cartel_patrol",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 12,
			size = 25
		},
		{
			lairTemplateName = "hutta_weequay_gang",
			spawnLimit = -1,
			minDifficulty = 3,
			maxDifficulty = 7,
			numberToSpawn = 0,
			weighting = 10,
			size = 25
		},
		{
			lairTemplateName = "hutta_evocii_refugees",
			spawnLimit = -1,
			minDifficulty = 2,
			maxDifficulty = 4,
			numberToSpawn = 0,
			weighting = 6,
			size = 25
		},
		{
			lairTemplateName = "tatooine_jabba_swooper_camp_neutral_medium_theater",
			spawnLimit = -1,
			minDifficulty = 8,
			maxDifficulty = 12,
			numberToSpawn = 0,
			weighting = 15,
			size = 25
		},
		{
			lairTemplateName = "tatooine_jabba_enforcer_camp_neutral_medium_theater",
			spawnLimit = -1,
			minDifficulty = 9,
			maxDifficulty = 18,
			numberToSpawn = 0,
			weighting = 15,
			size = 25
		},
		{
			lairTemplateName = "tatooine_jabba_assasin_camp_neutral_large_theater",
			spawnLimit = -1,
			minDifficulty = 9,
			maxDifficulty = 18,
			numberToSpawn = 0,
			weighting = 15,
			size = 30
		},
		{
			lairTemplateName = "tatooine_weequay_outpost_neutral_large_theater",
			spawnLimit = -1,
			minDifficulty = 9,
			maxDifficulty = 23,
			numberToSpawn = 0,
			weighting = 15,
			size = 30
		}
	}
}

addSpawnGroup("hutta_world", hutta_world);
