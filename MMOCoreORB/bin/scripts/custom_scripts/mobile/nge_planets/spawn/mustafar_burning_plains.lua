-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_burning_plains = {
	lairSpawns = {
		{
			lairTemplateName = "must_blistmok_lair",
			spawnLimit = -1,
			minDifficulty = 70,
			maxDifficulty = 85,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "must_jundak_lair",
			spawnLimit = -1,
			minDifficulty = 80,
			maxDifficulty = 95,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_burning_plains", mustafar_burning_plains);
