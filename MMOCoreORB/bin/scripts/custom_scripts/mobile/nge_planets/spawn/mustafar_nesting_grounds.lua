-- Solo (goal 7): placeholder wildlife from stock lairs until the NGE creatures are ported (docs/planets/).
mustafar_nesting_grounds = {
	lairSpawns = {
		{
			lairTemplateName = "lok_flit_lair2_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "yavin4_crystal_snake_lair_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_nesting_grounds", mustafar_nesting_grounds);
