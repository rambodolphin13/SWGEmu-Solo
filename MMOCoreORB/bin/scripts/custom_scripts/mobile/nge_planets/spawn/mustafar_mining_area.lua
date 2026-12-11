-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_mining_area = {
	lairSpawns = {
		{
			lairTemplateName = "must_lava_flea_lair",
			spawnLimit = -1,
			minDifficulty = 55,
			maxDifficulty = 70,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "must_lava_flea_herd",
			spawnLimit = -1,
			minDifficulty = 55,
			maxDifficulty = 70,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "must_xandank_lair",
			spawnLimit = -1,
			minDifficulty = 65,
			maxDifficulty = 80,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_mining_area", mustafar_mining_area);
