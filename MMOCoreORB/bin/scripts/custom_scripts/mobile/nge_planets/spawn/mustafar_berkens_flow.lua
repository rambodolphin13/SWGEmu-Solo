-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_berkens_flow = {
	lairSpawns = {
		{
			lairTemplateName = "must_jundak_lair",
			spawnLimit = -1,
			minDifficulty = 80,
			maxDifficulty = 95,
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

addSpawnGroup("mustafar_berkens_flow", mustafar_berkens_flow);
