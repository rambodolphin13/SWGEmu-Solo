-- Solo (goal 7): wildlife of this region (creatures and lairs in ../creatures, ../lairs).
kashyyyk_main_forest = {
	lairSpawns = {
		{
			lairTemplateName = "kash_uller_herd",
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 35,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "kash_bantha_herd",
			spawnLimit = -1,
			minDifficulty = 25,
			maxDifficulty = 40,
			numberToSpawn = 15,
			weighting = 10,
			size = 20,
		},
		{
			lairTemplateName = "kash_mouf_lair",
			spawnLimit = -1,
			minDifficulty = 25,
			maxDifficulty = 40,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_walluga_lair",
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_minstyngar_lair",
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_kkorrwrot_lair",
			spawnLimit = -1,
			minDifficulty = 35,
			maxDifficulty = 50,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_webweaver_lair",
			spawnLimit = -1,
			minDifficulty = 40,
			maxDifficulty = 55,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_katarn_lair",
			spawnLimit = -1,
			minDifficulty = 45,
			maxDifficulty = 60,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "kash_fern_bicker_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 15,
			maxDifficulty = 30,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "kash_pug_jumper_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 17,
			maxDifficulty = 32,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "kash_roroo_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 20,
			maxDifficulty = 35,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "kash_jyykle_vulture_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 23,
			maxDifficulty = 38,
			numberToSpawn = 15,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "kash_sathog_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 15,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "kash_varactyl_herd", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 35,
			maxDifficulty = 50,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "kash_uwari_beetle_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 37,
			maxDifficulty = 52,
			numberToSpawn = 15,
			weighting = 12,
			size = 25,
		},
		{
			lairTemplateName = "kash_bolotaur_lair", -- nge_creatures2
			spawnLimit = -1,
			minDifficulty = 43,
			maxDifficulty = 58,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "kash_forlorn_wookiees", -- nge_kashyyyk_npcs
			spawnLimit = -1,
			minDifficulty = 17,
			maxDifficulty = 32,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "kash_mad_wookiees", -- nge_kashyyyk_npcs
			spawnLimit = -1,
			minDifficulty = 21,
			maxDifficulty = 36,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "kash_trandoshan_camp", -- nge_kashyyyk_npcs
			spawnLimit = -1,
			minDifficulty = 25,
			maxDifficulty = 40,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "kash_feral_wookiees", -- nge_kashyyyk_npcs
			spawnLimit = -1,
			minDifficulty = 30,
			maxDifficulty = 45,
			numberToSpawn = 10,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "kash_blackscale_band", -- nge_kashyyyk_npcs
			spawnLimit = -1,
			minDifficulty = 40,
			maxDifficulty = 55,
			numberToSpawn = 10,
			weighting = 6,
			size = 25,
		},
	}
}

addSpawnGroup("kashyyyk_main_forest", kashyyyk_main_forest);
