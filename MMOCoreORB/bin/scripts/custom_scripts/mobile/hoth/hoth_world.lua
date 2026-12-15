-- Solo: Hoth world spawns (docs/planets/HOTH.md); used by hoth_regions.lua's world spawner when the hoth zone is
-- enabled. Tauntauns are new (creatures.lua); the rest are stock cold-world packs from Dantooine and Lok.
-- Modelled on SWG Ghosts' hoth_world (tauntaun/wampa/mynock packs), minus the wampa: the client has no wampa art.

hoth_world = {
	lairSpawns = {
		-- nge_planet_npcs start
		{
			lairTemplateName = "hoth_snowtrooper_patrol",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 10,
			weighting = 8,
			size = 25
		},
		{
			lairTemplateName = "hoth_imperial_scouting_party",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 6,
			weighting = 4,
			size = 25
		},
		{
			lairTemplateName = "hoth_probe_droids",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 8,
			weighting = 6,
			size = 25
		},
		{
			lairTemplateName = "hoth_rebel_patrol",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 10,
			weighting = 7,
			size = 25
		},
		{
			lairTemplateName = "hoth_rebel_squad",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 6,
			weighting = 4,
			size = 25
		},
		-- nge_planet_npcs end
		-- nge_creatures3 start
		{
			lairTemplateName = "hoth_wampa_lair",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 10,
			weighting = 10,
			size = 25
		},
		{
			lairTemplateName = "hoth_cracktooth_narglatch_group",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 12,
			weighting = 12,
			size = 25
		},
		-- nge_creatures3 end
		{
			lairTemplateName = "hoth_tauntaun_herd",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 30,
			size = 25,
		},
		{
			lairTemplateName = "hoth_tauntaun_lair",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_huurton_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 15,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_huurton_stalker_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_huurton_howler_lair_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_huurton_matron_lair_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_graul_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 8,
			size = 25,
		},
		{
			lairTemplateName = "dantooine_graul_mauler_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 5,
			size = 25,
		},
		{
			lairTemplateName = "lok_mynock_pack_neutral_none",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 10,
			size = 25,
		},
		{
			lairTemplateName = "lok_mynock_lair_neutral_medium",
			spawnLimit = -1,
			minDifficulty = 5,
			maxDifficulty = 500,
			numberToSpawn = 15,
			weighting = 5,
			size = 25,
		},
	}
}

addSpawnGroup("hoth_world", hoth_world);
