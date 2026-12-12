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
		{
			lairTemplateName = "must_blistmok_shrieker_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 73,
			maxDifficulty = 88,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_blistmok_trampler_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 75,
			maxDifficulty = 90,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_jundak_devourer_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 83,
			maxDifficulty = 98,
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

addSpawnGroup("mustafar_burning_plains", mustafar_burning_plains);
