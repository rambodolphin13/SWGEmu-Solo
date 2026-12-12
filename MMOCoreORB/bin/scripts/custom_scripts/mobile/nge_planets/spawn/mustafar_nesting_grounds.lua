-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
mustafar_nesting_grounds = {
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
			lairTemplateName = "must_xandank_herd",
			spawnLimit = -1,
			minDifficulty = 65,
			maxDifficulty = 80,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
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
			lairTemplateName = "must_blistmok_trampler_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 75,
			maxDifficulty = 90,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_xandank_patriarch_lair", -- nge_creatures2
			spawnLimit = 1,
			minDifficulty = 85,
			maxDifficulty = 100,
			numberToSpawn = 1,
			weighting = 2,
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

addSpawnGroup("mustafar_nesting_grounds", mustafar_nesting_grounds);
