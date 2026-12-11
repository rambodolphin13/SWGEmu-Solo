-- Solo: Nal Hutta destroy missions (docs/planets/NAL-HUTTA.md). Lairs and difficulty bands from Stardust 3's
-- hutta_destroy_missions.lua (AGPL-3.0); only lairs that exist here (its *_mission banner lairs, the Dantooine
-- force lairs, dragonsnake, xuuva and chemilizard are left out). MissionManager looks up <zone>_destroy_missions.

hutta_destroy_missions = {
	minLevelCeiling = 25,

	lairSpawns = {
		{
			lairTemplateName = "hutta_anooba_lair",
			minDifficulty = 3,
			maxDifficulty = 7,
			size = 30,
		},
		{
			lairTemplateName = "hutta_akk_dog_lair",
			minDifficulty = 3,
			maxDifficulty = 7,
			size = 30,
		},
		{
			lairTemplateName = "hutta_whirlbat_lair",
			minDifficulty = 3,
			maxDifficulty = 7,
			size = 30,
		},
		{
			lairTemplateName = "hutta_navora_frog_lair",
			minDifficulty = 3,
			maxDifficulty = 7,
			size = 30,
		},
		{
			lairTemplateName = "tatooine_jabba_swooper_camp_neutral_medium_theater",
			minDifficulty = 8,
			maxDifficulty = 12,
			size = 25,
		},
		{
			lairTemplateName = "tatooine_jabba_enforcer_camp_neutral_medium_theater",
			minDifficulty = 9,
			maxDifficulty = 18,
			size = 25,
		},
		{
			lairTemplateName = "tatooine_jabba_assasin_camp_neutral_large_theater",
			minDifficulty = 9,
			maxDifficulty = 18,
			size = 25,
		},
		{
			lairTemplateName = "tatooine_weequay_outpost_neutral_large_theater",
			minDifficulty = 9,
			maxDifficulty = 23,
			size = 25,
		},
	}
}

addDestroyMissionGroup("hutta_destroy_missions", hutta_destroy_missions);
