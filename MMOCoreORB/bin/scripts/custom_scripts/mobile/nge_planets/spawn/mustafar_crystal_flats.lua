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
		{
			lairTemplateName = "must_lava_flea_smoldering_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 60,
			maxDifficulty = 75,
			numberToSpawn = 10,
			weighting = 5,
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
			lairTemplateName = "must_salvage_camp", -- nge_mustafar_npcs
			spawnLimit = -1,
			minDifficulty = 65,
			maxDifficulty = 80,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "must_mining_droids_heavy", -- nge_mustafar_npcs
			spawnLimit = -1,
			minDifficulty = 75,
			maxDifficulty = 90,
			numberToSpawn = 10,
			weighting = 6,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_crystal_flats", mustafar_crystal_flats);
