-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
kashyyyk_main_forest = {
	lairSpawns = {
		{
			lairTemplateName = "kash_uller_herd",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 35,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "kash_bantha_herd",
			spawnLimit = -1,
			minDifficulty = 25,
			maxDifficulty = 40,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "kash_mouf_lair",
			spawnLimit = -1,
			minDifficulty = 25,
			maxDifficulty = 40,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_walluga_lair",
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_minstyngar_lair",
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_kkorrwrot_lair",
			spawnLimit = -1,
			minDifficulty = 35,
			maxDifficulty = 50,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_webweaver_lair",
			spawnLimit = -1,
			minDifficulty = 40,
			maxDifficulty = 55,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_katarn_lair",
			spawnLimit = -1,
			minDifficulty = 45,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
	}
}

addSpawnGroup("kashyyyk_main_forest", kashyyyk_main_forest);
