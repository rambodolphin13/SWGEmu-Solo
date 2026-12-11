-- Solo (goal 7): destroy missions on Kashyyyk and Mustafar (mission terminals from nge_planets_towns.lua).
-- MissionManager looks up <zone>_destroy_missions; without a group the terminal offers no destroy missions.

kashyyyk_main_destroy_missions = {
	minLevelCeiling = 25,

	lairSpawns = {
		{
			lairTemplateName = "kash_uller_lair",
			minDifficulty = 20,
			maxDifficulty = 35,
			size = 25,
		},
		{
			lairTemplateName = "kash_bantha_lair",
			minDifficulty = 25,
			maxDifficulty = 40,
			size = 25,
		},
		{
			lairTemplateName = "kash_mouf_lair",
			minDifficulty = 25,
			maxDifficulty = 40,
			size = 25,
		},
		{
			lairTemplateName = "kash_walluga_lair",
			minDifficulty = 30,
			maxDifficulty = 45,
			size = 25,
		},
		{
			lairTemplateName = "kash_minstyngar_lair",
			minDifficulty = 30,
			maxDifficulty = 45,
			size = 25,
		},
		{
			lairTemplateName = "kash_kkorrwrot_lair",
			minDifficulty = 35,
			maxDifficulty = 50,
			size = 25,
		},
		{
			lairTemplateName = "kash_webweaver_lair",
			minDifficulty = 40,
			maxDifficulty = 55,
			size = 25,
		},
		{
			lairTemplateName = "kash_katarn_lair",
			minDifficulty = 45,
			maxDifficulty = 60,
			size = 25,
		},
	}
}

addDestroyMissionGroup("kashyyyk_main_destroy_missions", kashyyyk_main_destroy_missions)

mustafar_destroy_missions = {
	minLevelCeiling = 60,

	lairSpawns = {
		{
			lairTemplateName = "must_lava_flea_lair",
			minDifficulty = 55,
			maxDifficulty = 70,
			size = 25,
		},
		{
			lairTemplateName = "must_xandank_lair",
			minDifficulty = 65,
			maxDifficulty = 80,
			size = 25,
		},
		{
			lairTemplateName = "must_blistmok_lair",
			minDifficulty = 70,
			maxDifficulty = 85,
			size = 25,
		},
		{
			lairTemplateName = "must_tulrus_lair",
			minDifficulty = 75,
			maxDifficulty = 90,
			size = 25,
		},
		{
			lairTemplateName = "must_jundak_lair",
			minDifficulty = 80,
			maxDifficulty = 95,
			size = 25,
		},
	}
}

addDestroyMissionGroup("mustafar_destroy_missions", mustafar_destroy_missions)
