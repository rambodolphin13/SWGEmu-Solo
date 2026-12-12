-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_smoking_forest = {
	lairSpawns = {
		{
			lairTemplateName = "must_xandank_lair",
			spawnLimit = -1,
			minDifficulty = 65,
			maxDifficulty = 80,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "must_tulrus_herd",
			spawnLimit = -1,
			minDifficulty = 75,
			maxDifficulty = 90,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "must_xandank_onyx_plated_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 70,
			maxDifficulty = 85,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_tulrus_magma_drenched_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 80,
			maxDifficulty = 95,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_mustafarian_band", -- nge_mustafar_npcs
			spawnLimit = -1,
			minDifficulty = 57,
			maxDifficulty = 72,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_smoking_forest", mustafar_smoking_forest);
