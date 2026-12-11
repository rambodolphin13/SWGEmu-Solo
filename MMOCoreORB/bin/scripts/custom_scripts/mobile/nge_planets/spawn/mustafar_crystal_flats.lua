-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_crystal_flats = {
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
			lairTemplateName = "must_blistmok_lair",
			spawnLimit = -1,
			minDifficulty = 70,
			maxDifficulty = 85,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_crystal_flats", mustafar_crystal_flats);
