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
	}
}

addSpawnGroup("mustafar_smoking_forest", mustafar_smoking_forest);
