--Copyright (C) 2007 <SWGEmu>

--This File is part of Core3.

--This program is free software; you can redistribute
--it and/or modify it under the terms of the GNU Lesser
--General Public License as published by the Free Software
--Foundation; either version 2 of the License,
--or (at your option) any later version.

--This program is distributed in the hope that it will be useful,
--but WITHOUT ANY WARRANTY; without even the implied warranty of
--MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
--See the GNU Lesser General Public License for
--more details.

--You should have received a copy of the GNU Lesser General
--Public License along with this program; if not, write to
--the Free Software Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA 02110-1301 USA

--Linking Engine3 statically or dynamically with other modules
--is making a combined work based on Engine3.
--Thus, the terms and conditions of the GNU Lesser General Public License
--cover the whole combination.

--In addition, as a special exception, the copyright holders of Engine3
--give you permission to combine Engine3 program with free software
--programs or libraries that are released under the GNU LGPL and with
--code included in the standard release of Core3 under the GNU LGPL
--license (or modified versions of such code, with unchanged license).
--You may copy and distribute such a system following the terms of the
--GNU LGPL for Engine3 and the licenses of the other code concerned,
--provided that you include the source code of that other code when
--and as the GNU LGPL requires distribution of source code.

--Note that people who make modified versions of Engine3 are not obligated
--to grant this special exception for their modified versions;
--it is their choice whether to do so. The GNU Lesser General Public License
--gives permission to release a modified version without this exception;
--this exception also makes it possible to release a modified version
--which carries forward this exception.
-- Core3 Config File
-- 0 = false, 1 = true

Core3 = {
	------Server Make Options------
	MakeLogin = 1,
	MakeZone = 1,
	MakePing = 1,
	MakeStatus = 1,
	MakeWeb = 0,

	------ORB Server Config------
	ORB = "",
	ORBPort = 44419,

	------Main Database Config------
	DBHost = "127.0.0.1",
	DBPort = 3306,
	DBName = "swgemu",
	DBUser = "swgemu",
	DBPass = "123456",
	DBInstances = 2,
	DBSecret = "swgemus3cr37!", -- Change this! This value should be unique and of reasonable length.

	------Login Server Config------
	LoginPort = 44453,
	LoginProcessingThreads = 1,
	LoginAllowedConnections = 3000,
	LoginRequiredVersion = "20050408-18:00",

	------Mantis Database Config------
	MantisHost = "127.0.0.1",
	MantisPort = 3306,
	MantisName = "swgemu",
	MantisUser = "swgemu",
	MantisPass = "123456",
	MantisPrfx = "mantis_", -- The prefix for your mantis tables.

	------Metrics Server Config------
	MetricsHost = "localhost",
	MetricsPort = 8125,
	MetricsPrefix = "",

	------Ping Server Config------
	PingPort = 44462,
	PingAllowedConnections = 3000,

	------Zone Server config------
	ZoneProcessingThreads = 10,
	ZoneAllowedConnections = 30000,
	ZoneGalaxyID = 2, --The actual zone server's galaxyID. Should coordinate with your login server.

	-------- GROUND ZONES -------
	ZonesEnabled = {

	"corellia",
	"dantooine",
	"dathomir",
	"dungeon1",
	"endor",
	"lok",
	"naboo",
	"rori",
	"talus",
	"tatooine",
	"tutorial",
	"yavin4",
	"zeltros", "kashyyyk_main", "mustafar", -- Solo: custom planet; enable together with zeltros.tre in TreFiles (docs/planets/ZELTROS.md)
	"hutta", -- Solo: Nal Hutta; enable with hutta.tre and planets_registry_hutta.tre in TreFiles and "hutta" in ExtraPlanets (docs/planets/NAL-HUTTA.md)
	"chandrila", -- Solo: Chandrila; enable with chandrila.tre and planets_registry_chandrila.tre in TreFiles and "chandrila" in ExtraPlanets (docs/planets/CHANDRILA.md)
	"hoth", -- Solo: Hoth; enable with hoth.tre and planets_registry_hoth.tre in TreFiles and "hoth" in ExtraPlanets (docs/planets/HOTH.md)
	"kashyyyk_dead_forest", "kashyyyk_hunting", "kashyyyk_rryatt_trail", "kashyyyk_north_dungeons", "kashyyyk_south_dungeons", "kashyyyk_pob_dungeons", -- Solo: Kashyyyk instance zones (docs/planets/KASHYYYK.md); need the floorMaxAboveGround C++ (b6541c3b11)
	-------- TEST ZONES -------
	--"09",
	--"10",
	--"11",
	--"character_farm",
	--"cinco_city_test_m5",
	--"creature_test",
	--"endor_asommers",
	--"floratest",
	--"godclient_test",
	--"otoh_gunga",
	--"rivertest",
	--"runtimerules",
	--"simple",
	--"taanab",
	--"test_wearables",
	--"umbra",
	--"watertabletest",
	},
	-------- SPACE ZONES -------
	SpaceZonesEnabled = {
		"space_corellia",
		"space_dantooine",
		"space_dathomir",
		"space_endor",
		"space_heavy1",
		"space_light1",
		"space_lok",
		"space_naboo",
		"space_tatooine",
		"space_yavin4",
		"space_kashyyyk", -- Solo: needs space_kashyyyk.tre in TreFiles (docs/planets/SPACE-ZONES.md)
		---- TEST ZONES ----
		--"space_09",
		--"space_corellia_2",
		--"space_env",
		--"space_halos",
		--"space_naboo_2",
		--"space_tatooine_2",
	},

	-- Solo: JTL content switch. Off by default upstream; pilot trainers and greeters refuse everyone while it is off.
	-- LaunchFromDevice (launch from the datapad anywhere) stays off: launch from a starport terminal.
	-- AtmosphericFlight: "Fly From Here" on a ship's datapad entry while outdoors on a planet, "Land Here" while
	-- flying. Non-POB ships only (Solo, goal 1).
	JTL = {
		JTLEnabled = true,
		LaunchFromDevice = false,
		AtmosphericFlight = true,
	},

	------TRE config------
	-- Solo: reload string/en/*.stf from the TREs at every start. Without it the server keeps the strings it read the
	-- first time, so names added by mods (solo_economy and later) show blank in server messages.
	TreManager = {
		ReloadStrings = true,
	},
	TrePath = "/home/swgemu/tre",
	TreFiles = {
		"nge_house_signs.tre", -- Solo: NGE event house signs (DevKit/mods/nge_house_signs)
		"nge_som_decor.tre", -- Solo: NGE stage backdrops, Mustafar decor and trophies (DevKit/mods/nge_som_decor)
		"nge_tusken_loot.tre", -- Solo: NGE Tusken junk drops (DevKit/mods/nge_tusken_loot)
		"nge_kashyyyk_npcs.tre", -- Solo: Kashyyyk Wookiee/Trandoshan NPCs (DevKit/mods/nge_kashyyyk_npcs)
		"nge_mustafar_npcs.tre", -- Solo: Mustafarians, salvage bandits, mining droids (DevKit/mods/nge_mustafar_npcs)
		"nge_creatures2.tre", -- Solo: 16 more Kashyyyk/Mustafar creatures (DevKit/mods/nge_creatures2)
		"nge_creature_loot.tre", -- Solo: NGE junk loot from creatures (DevKit/mods/nge_creature_loot); top: carries every row below
		"nge_tcg_capacity.tre", -- Solo: TCG house capacity items (DevKit/mods/nge_tcg_capacity); top: carries every row below
		"nge_tcg_decor3.tre", -- Solo: TCG leftover decor (DevKit/mods/nge_tcg_decor3)
		"nge_tcg_mounts2.tre", -- Solo: TCG armored tauntaun and armored varactyl mounts (DevKit/mods/nge_tcg_mounts2); top: its CRC table, strings and mount tables include every mod below it
		"nge_tcg_items.tre", -- Solo: TCG consumables, buff items, house pets, familiars and ITVs (DevKit/mods/nge_tcg_items); top: its CRC table and strings include every mod below it
		"nge_tcg_npcs.tre", -- Solo: TCG vendor contracts and greeters (DevKit/mods/nge_tcg_npcs); top: its CRC table and strings include every mod below it
		"nge_tcg_decor2.tre", -- Solo: TCG statues, dioramas and props (DevKit/mods/nge_tcg_decor2); top: its CRC table and strings include every mod below it
		"nge_deeds.tre", -- Solo: elite harvesters, geothermal generator, camps and mines (DevKit/mods/nge_deeds); top: its CRC table and strings include every mod below it
		"nge_ships_pob.tre", -- Solo: NGE multi-crew ships and the V-wing deed (DevKit/mods/nge_ships_pob); top: its CRC table and strings include every mod below it
		"nge_tcg_rewards.tre", -- Solo: TCG wearables and TCG creature mounts (DevKit/mods/nge_tcg_rewards); top: its CRC table and strings include every mod below it
		"nge_pets.tre", -- Solo: NGE droid pets and companion pets (DevKit/mods/nge_pets); top: its CRC table and strings include every mod below it
		"nge_mounts.tre", -- Solo: NGE creature mounts (DevKit/mods/nge_mounts); top: its CRC table, strings and mount tables include every mod below it
		"nge_structures.tre", -- Solo: CU/NGE barn, diner, PGC tent, faction city decorations (DevKit/mods/nge_structures); top: its CRC table and strings include every mod below it
		"space_kashyyyk.tre", -- Solo: space Kashyyyk (DevKit/mods/space_kashyyyk); shares no file with any other mod, so its place does not matter
		"nge_vehicles3.tre", -- Solo: vehicle batch 3 (DevKit/mods/nge_vehicles3); top: its CRC table, strings and mount tables include every mod below it
		"planets_registry_hutta.tre", "hutta.tre", -- Solo: Nal Hutta (DevKit/mods/hutta, planets_registry_hutta); above the phase-3 TREs (docs/planets/DEPLOY-PLANETS.md, phase 4)
		"planets_registry_chandrila.tre", "chandrila.tre", -- Solo: Chandrila (DevKit/mods/chandrila, planets_registry_chandrila); above the phase-2 TREs (docs/planets/DEPLOY-PLANETS.md, phase 3)
		"planets_registry_hoth.tre", "hoth.tre", -- Solo: Hoth (DevKit/mods/hoth, planets_registry_hoth); above the phase-1 planet TREs (docs/planets/DEPLOY-PLANETS.md, phase 2)
		"planets_registry.tre", "mustafar.tre", "kashyyyk.tre", "zeltros.tre", -- Solo: Zeltros planet (DevKit/mods/zeltros); enable with "zeltros" in ZonesEnabled; first: its CRC table and shared strings include every mod below it
		"nge_tcg.tre", -- Solo: decor from the SWG trading card game, 211 pieces (DevKit/mods/nge_tcg, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_ships.tre", -- Solo: Naboo N-1 starfighter, player ship pilot (DevKit/mods/nge_ships, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_wearables.tre", -- Solo: 162 CU/NGE clothing and accessories (DevKit/mods/nge_wearables, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_armor.tre", -- Solo: 355 CU/NGE armor pieces, 23 sets, stock pre-CU stats (DevKit/mods/nge_armor, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_weapons.tre", -- Solo: 311 CU/NGE weapons, pre-CU stats (DevKit/mods/nge_weapons, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_decor.tre", -- Solo: 502 CU/NGE furniture and decor pieces (DevKit/mods/nge_decor, goal 7); first: its CRC table and shared strings include every mod below it
		"nge_vehicles.tre", -- Solo: vehicle batch 2, 16 deeded CU/NGE vehicles (DevKit/mods/nge_vehicles, goal 7); first: its CRC/mount tables, strings and all_m.lat include nge_speeders'
		"nge_speeders.tre", -- Solo: 14 single-rider CU/NGE speeders (DevKit/mods/nge_speeders, goal 7); first: its CRC/mount tables and all_m.lat include barc_speeder's
		"barc_speeder.tre", -- Solo: BARC speeder pilot (DevKit/mods/barc_speeder, goal 7); first: its CRC table includes solo_economy's
		"solo_economy.tre", -- Solo: Resource Depot + businesses (DevKit/mods/solo_economy); first so it wins
		"default_patch.tre",
		"patch_sku1_14_00.tre",
		"patch_14_00.tre",
		"patch_sku1_13_00.tre",
		"patch_13_00.tre",
		"patch_sku1_12_00.tre",
		"patch_12_00.tre",
		"patch_11_03.tre",
		"data_sku1_07.tre",
		"patch_11_02.tre",
		"data_sku1_06.tre",
		"patch_11_01.tre",
		"patch_11_00.tre",
		"data_sku1_05.tre",
		"data_sku1_04.tre",
		"data_sku1_03.tre",
		"data_sku1_02.tre",
		"data_sku1_01.tre",
		"data_sku1_00.tre",
		"patch_10.tre",
		"patch_09.tre",
		"patch_08.tre",
		"patch_07.tre",
		"patch_06.tre",
		"patch_05.tre",
		"patch_04.tre",
		"patch_03.tre",
		"patch_02.tre",
		"patch_01.tre",
		"patch_00.tre",
		"data_other_00.tre",
		"data_static_mesh_01.tre",
		"data_static_mesh_00.tre",
		"data_texture_07.tre",
		"data_texture_06.tre",
		"data_texture_05.tre",
		"data_texture_04.tre",
		"data_texture_03.tre",
		"data_texture_02.tre",
		"data_texture_01.tre",
		"data_texture_00.tre",
		"data_skeletal_mesh_01.tre",
		"data_skeletal_mesh_00.tre",
		"data_animation_00.tre",
		"data_sample_04.tre",
		"data_sample_03.tre",
		"data_sample_02.tre",
		"data_sample_01.tre",
		"data_sample_00.tre",
		"data_music_00.tre",
		"bottom_house_assets.tre",
		"top_house_assets.tre",
		"bottom.tre"
	},

	------Status Server Config------
	StatusPort = 44455,
	StatusAllowedConnections = 500,
	StatusInterval = 30, -- interval to check if zone is locked up (in seconds)

	------Web Server Config------
	WebPorts = 44460, -- Can be multiple ports 44460,44461
	WebAccessLog = "../log/webaccess.log",
	WebErrorLog = "../log/weberror.log",
	WebSessionTimeout = 600, -- Length that inactive web sessions expire

	------Logging Config------
	LogFile = "log/core3.log",
	LogFileLevel = 4, -- -1 NONE, 0 FATAL, 1 ERROR, 2 WARNING, 3 LOG, 4 INFO, 5 DEBUG
	LogJSON = 0, -- global log output in JSON format
	LogSync = 0, -- flush global log file after each write
	LuaLogJSON = 0,
	PathfinderLogJSON = 0,
	PlayerLogLevel = 4, -- -1 NONE, 0 FATAL, 1 ERROR, 2 WARNING, 3 LOG, 4 INFO, 5 DEBUG
	MaxLogLines = 1000000, -- how often to rotate log (currently only log/player.log rotates)

	------REST Server Config------
	RESTServerPort = 0,

	------Account Config------
	InactiveAccountTitle = "Account Disabled",
	InactiveAccountText = "The server administrators have disabled your account.",

	------Character Config------
	CleanupMailCount = 25000,
	DeleteCharacters = 10, -- How often in minutes to purge deleted characters

	------Extra Config ------
	MaxNavMeshJobs = 6,
	MaxAuctionSearchJobs = 1,
	DumpObjFiles = 0, -- Solo: 1 writes a debug .obj per navmesh (1.3 GB, unused)
	ProgressMonitors = "true",
	UnloadContainers = 1, -- Whether to unload container contents from RAM after the container hasn't been accessed for a time

	------Server Config------
	CharacterBuilderEnabled = "true",
	AutoReg = 1,

	------TOS Config------
	TermsOfServiceVersion = 0,
	TermsOfService = "",
}

-- NOTE: conf/config-local.lua is parsed after this file if it exists
