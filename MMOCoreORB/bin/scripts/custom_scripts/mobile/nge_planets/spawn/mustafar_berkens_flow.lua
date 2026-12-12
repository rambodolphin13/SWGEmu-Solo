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
			lairTemplateName = "must_jundak_devourer_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 83,
			maxDifficulty = 98,
			numberToSpawn = 10,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "must_sher_kar_lair", -- nge_creatures2
			spawnLimit = 1,
			minDifficulty = 95,
			maxDifficulty = 110,
			numberToSpawn = 1,
			weighting = 2,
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
	}
}

addSpawnGroup("mustafar_berkens_flow", mustafar_berkens_flow);
