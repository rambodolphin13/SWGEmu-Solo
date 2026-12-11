-- Solo (goal 7): placeholder wildlife from stock lairs until the NGE creatures are ported (docs/planets/).
mustafar_mining_area = {
	lairSpawns = {
		{
			lairTemplateName = "lok_flit_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "yavin4_crystal_snake_herd_neutral_none",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_mining_area", mustafar_mining_area);
