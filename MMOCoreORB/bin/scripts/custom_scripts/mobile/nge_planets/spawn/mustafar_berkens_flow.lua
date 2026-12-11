-- Solo (goal 7): placeholder wildlife from stock lairs until the NGE creatures are ported (docs/planets/).
mustafar_berkens_flow = {
	lairSpawns = {
		{
			lairTemplateName = "lok_gurk_lair2_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "lok_flit_pack2_neutral_none",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
	}
}

addSpawnGroup("mustafar_berkens_flow", mustafar_berkens_flow);
