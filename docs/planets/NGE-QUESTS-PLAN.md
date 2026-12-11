# Kashyyyk and Mustafar quests: what Stardust 3 has and how to port it

Written 2026-12-10 (Claude). Research only: nothing was installed, copied or built. Goal 7.
Read with [KASHYYYK.md](KASHYYYK.md), [MUSTAFAR.md](MUSTAFAR.md) and the Stardust 3 notes in
`Reference Library/digests/stardust-3.md` and `stardust-vs-ghosts.md`.

## Short answer

- **Almost all of it can run on our server.** Stardust's Kashyyyk and Mustafar content is Lua. It calls only one
  group of bindings that we lack: the quest counter and timer (3 Lua methods, 2 small packet headers). Everything
  else it calls (about 160 object methods, every global function and constant) is already in our Core3. The two
  servers also use the same Lua version (5.3).
- **Our pre-CU client has a real quest journal.** It shows quest categories, a task tree, task counters and
  timers. It is the same system Stardust drives. The client has no NGE quest helper and no quest-offer window,
  but Stardust's quests do not use them.
- **The quests do not depend on the journal.** Each quest keeps its own state in screenplay data. The journal is
  only a mirror. Without it, players still get conversations, waypoints and system messages.
- **The real work is data and ids, not C++.** We need:
  - client quest tables and strings
  - about 600 NPC templates
  - about 170 object templates
  - about 300 loot files
  - a map from Stardust's object ids to our snapshot ids
- **Do Mustafar first.** It is one zone, all of it is already in our snapshot, and its quest scripts are the most
  finished. Kashyyyk then needs its instance zones switched on, one at a time.

## 1. What Stardust has, by area

Source: Stardust 3 `unstable` at `97fceed36` (2026-12-10). Paths are under `MMOCoreORB/bin/scripts/`. "OPEN" counts
are the files where Stardust's own comments mark something unfinished.

| Area | Zone (Stardust) | Files | Lua lines | What it does | OPEN files |
|---|---|---|---|---|---|
| Kachirho town quests | `kashyyyk_main` | `screenplays/kashyyyk/quest/*.lua` (11 files) | ~2,000 | Kill WKE, varactyl hunt and egg, survey data, missing son, destroyed camp, Trando rifle crafting, Takook comm. `kashyyyk_quest_journal.lua` maps 32 quests to journal tasks. | few |
| Trandoshan arc (slavers, Zssik chain, herald) | mostly `kashyyyk_main`, one in Rryatt | `quest/trando` (25 quests, 18 conversations) | 5,437 | Kill, loot, transfer and wave quests for Trandoshan quest givers | 17 |
| Forest quests (Kkowir: Kerritamba, Dahlia, Wirartu epics and others) | `kashyyyk_dead_forest` | `quest/forest` (42 quests, 18 conversations) | 8,429 | Retrieve, destroy and loot, signal and assassin quests. Props spawn in the Dead Forest. | 15 |
| Etyyy hunting grounds (Chrilooc, Rodian clans, hunt state) | `kashyyyk_hunting` | `quest/hunt` (58 quests, 14 conversations) | 12,549 | Hunting licence, seek and kill chains, hunt state | 25 |
| Rodian hunters | `kashyyyk_hunting` | `quest/rodian` (11, 6 conversations) | 1,844 | fop/hunt/hunter 1-3 | 10 |
| Myyydril caverns | `kashyyyk_pob_dungeons`, entered from the Dead Forest | `quest/myyydril` (30, 14 conversations), `myyydril_*.lua` (6) | 5,317 + | Cave quests, escort, compactor puzzle, Grievous encounter | 27 |
| Rryatt Trail | `kashyyyk_rryatt_trail` | `quest/rryatt` (12, 6 conversations), `kashyyyk_rryatt_*.lua` | 2,115 + | Trail mastery levels 1-5, Krepauk kill quests, Rroot | 8 |
| Avatar platform (Trandoshan space station) | `kashyyyk_pob_dungeons` | `quest/avatar` (13), `avatar_platform.lua` | 1,653 + | Security, prisoners, tech hall, self-destruct, boss | 10 |
| Kashyyyk world glue | all Kashyyyk zones | `kashyyyk_*.lua` (population, patrols, static NPCs, travel, zone transitions, spawn controller, arena, slave camp) | ~10,000 | NPC placement from SOE server tables, zone gates, tree-level elevators | - |
| Secrets of Mustafar (SoM) | `mustafar` | `screenplays/mustafar/quest` (29 quests, 32 conversation handlers) | 29,709 | Story arc prelude and chapters, Kenobi spine, HK history, historian, the shards, mining field markers, miners' strike and poison, trophy and bounty hunts, Storm Lord, collectors, Jedi dog | 5 |
| Mensix, overworld, regions | `mustafar` | `mensix/` (3), `mustafar_overworld*.lua`, `regions/` (5), `boundaries/` | ~4,500 | Mensix NPCs, 178 area spawners, patrols, 34 wildlife regions | - |
| HK-47 finale and instances | `mustafar` (same terrain) | `mustafar_instances.lua`, `mustafar_dungeon_population.lua`, `battlefields/valley_battlefield.lua` (droid army, 11 waves), `battlefields/volcano_battlefield.lua` (HK-47 volcano), `demolition_pack.lua` | ~7,500 | Six instance pools (Old Republic facility, monster lair / Sher Kar, uplink cave, lair of the crystal, working and decrepit droid factories) entered by teleport. SOE dungeon spawn tables. | - |
| Conversations | - | `mobile/conversations/kashyyyk` (96), `mobile/conversations/mustafar` (35) | 29,365 | Conversation templates | - |
| NPCs and loot | - | `mobile/custom_content/ep3` (365), `mobile/custom_content/som` (232), `loot/items/kashyyyk` (147), `loot/groups/kashyyyk` (43), `loot/items/mustafar` (77), `loot/groups/mustafar` (14) | - | NPC and creature templates; quest and SoM loot | - |

Line totals:
- Kashyyyk: about 49,500 lines of screenplay Lua (37,800 of it quests) plus 16,800 of conversation templates.
- Mustafar: about 36,800 lines of screenplay Lua plus 12,600 of conversation templates.

**What it depends on**
- Every quest is a `ScreenPlay` and keeps its state in screenplay data (`readData`/`writeData`). The client journal
  is fed through one module, `managers/quest/journal.lua` and `journal_mirror.lua`, and never gates a quest.
- Client strings from the NGE client: 169 `string/en/conversation/ep3_*.stf`, 23 `som_*.stf`, and the
  `string/en/quest/ground/*.stf` files.
- Quest tables: `datatables/questlist/quest/` and `questtask/quest/` for every journal quest, plus
  `misc/quest_crc_string_table.iff`. Stardust does not keep these in git; it builds them with
  `tools/quest_tables/` (`tab_to_iff.py`, `build_quest_tables.py`, `crc_table.py`).
- The Mining Field Markers quests use the older quest system: 45 new ids (188-232) in `managers/quest/quest_manager.lua`.
  These need 45 new rows in `datatables/player/quests.iff` on client and server. Our stock table ends at 187.
- **Object ids.** Stardust loads Mustafar and Rryatt from the NGE buildout tables, keeping their native ids. The
  rest comes from its own `.ws` snapshots, with ids such as 14602xxx and 14913591. Scripts reach objects in three ways:
  - `MustafarBuildout.objects` maps 85 legacy ids to native ids.
  - The instance pools list 64 native building ids.
  - About 20 more ids are written directly in the scripts: Kashyyyk zone gates, the bunker, Rryatt guide props,
    the Myyydril entrance and the Avatar platform node.
  - Most cells are found by name with `getNamedCell` (27 calls). Only 2 spawns use a hard-coded cell id.
- **Timeline.** Kashyyyk and Mustafar are less touched by the 14 BBY changes than Stardust's other content.
  Stardust did remove eight combat-level checks from Mustafar quests (MustafarBuildoutAudit.md). Review each
  quest giver's faction lines when porting.

## 2. The C++ the quests need

Our Core3 already has the upstream quest journal:
- `PlayerQuestData` and `activateJournalQuest` and related calls in `PlayerObjectImplementation.cpp`
- the ten `*JournalQuest*` Lua methods (`LuaPlayerObject.cpp:56-65`)
- the old quest bit arrays (`activeQuests`/`completedQuests`)

Stardust's journal work is mostly Lua on top of these. The C++ it adds:

| Change | Stardust commit | Files | Needed? | Solo also changed this file? |
|---|---|---|---|---|
| Journal map sent whole on every change. A one-entry delta made the client show only the last quest. | `c37448f26` (replaces `d5a4481ca`) | `PlayerObject.idl` (+`sendPlayerQuestsDataMap`), `PlayerObjectImplementation.cpp` (`setPlayerQuestData`, `clearPlayerQuestData`) | **Yes** (our code is the old upstream version) | Yes, both. Solo's edits are elsewhere in each file (lots, companions). Low risk. |
| Task counter and timer packets | `c5a4214b6` | new `packets/object/QuestTaskCounterMessage.h`, `QuestTaskTimerMessage.h`; `LuaPlayerObject.cpp/.h` (`setQuestCounter`, `sendQuestTaskCounter`, `sendQuestTaskTimer`) | **Yes** for "3/5 killed" and timers. Otherwise optional. | `LuaPlayerObject`: no |
| Terminal missions and bounties in the journal | `c5a4214b6` | `MissionManagerImplementation.cpp`, `MissionObject.idl`, `MissionObjectImplementation.cpp`, `MissionObjectiveImplementation.cpp`, `LuaMissionObject.cpp/.h`, `ObserverEventType.h`, `DirectorManager.cpp` (+4), `PlayerObject.idl/Implementation` | No: a separate feature, later | Yes: `MissionManagerImplementation.cpp` (mission limit), `DirectorManager.cpp` (companions), `PlayerObject*` |
| switchZone into a building crash fix | `80b256640` | `BuildingObjectImplementation.cpp`, `PlayerObject.idl`, `PlayerObjectImplementation.cpp`, `SelectCharacterCallback.h` | Read it before the Kashyyyk zone gates (POB dungeons) | Yes: `PlayerObject*` |
| Native NGE buildout loader, PTAT 0015 terrain reader | many (see `NGEBuildoutCompatibility.md`) | `PlanetManagerImplementation.cpp`, `TerrainManager`, `WorldSnapshotNode` | **No.** We use 0014 terrain and our own converted `.ws` snapshots. | Yes: `PlanetManagerImplementation.cpp` (skip unregistered snapshot templates) |

The Lua check behind "almost all of it can run":
- **Method:** every `obj:method(` and every global call in the 643 Kashyyyk/Mustafar/journal files (comments and
  strings stripped) was compared with our Luna method tables, our IDL `@lua` classes, `registerFunction` globals
  and the Lua defined in our `bin/scripts`.
- **Missing:** only `setQuestCounter`, `sendQuestTaskCounter` and `sendQuestTaskTimer` (all in `journal.lua`).
- **Required modules:** all present in ours or inside the ported set (`managers/object/object_manager`,
  `junk_dealer`, `quest_manager`).
- **Not checked:** helper functions that exist in both trees but whose behaviour changed in Stardust. Test each
  quest in a sandbox.

The quest files reach the journal only through `kashyyyk_quest_journal.lua` (required 32 times) and
`journal_mirror.lua` (required 22 times). Neither needs any C++ beyond the table above.

## 3. What the pre-CU client can show

Checked in the Ninja client source (`ClientBuild/swg-ninja-client/src`), which rebuilds our 2005 exe, and in the
stock client TREs.

| Feature | Pre-CU client | Notes |
|---|---|---|
| Quest journal window (datapad "Quests", `WS_QuestJournal`, `/pda.Quest`) | **Yes** | `SwgCuiQuestJournal.cpp`: categories, a quest and task tree, and the details of the selected quest |
| New-style quests (`PlayerObject.m_quests`, keyed by quest CRC) | **Yes** | `QuestManager.cpp` reads `misc/quest_crc_string_table.iff`, `datatables/questlist/` and `datatables/questtask/` |
| Task counters and timers (0x440, 0x441) | **Yes** | `QuestJournalManager::setCounter/setTimer`. The timer sounds an alarm and shows "10 seconds left". |
| Old quest list (`datatables/player/quests.iff`, bit arrays) | **Yes** | Upstream's Force-sensitive quests use it |
| Waypoints, the waypoint monitor, system messages, SUI windows, conversations | **Yes** | Stock |
| NGE quest helper / tracker on the HUD, quest-offer window | **No** | Not in the client source. Stardust's scripts do not need them. |
| Ground quest tables the stock client ships | 38 `questtask/quest` tables (`c_story*`, `lf_safety*`, `test_*`, one Kashyyyk quest `ep3_trando_herald`) | The stock CRC table has 401 entries and no `ep3_`/`som_` rows apart from the herald |

**What the client is missing, and where to get it.** All of it is in our Reference Library (`swg tre find --view library`):
- `questtask/quest/ep3_*` (236 tables) and `som_*` (76 tables), with matching `questlist` tables (SWG Source)
- MTG's `misc/quest_crc_string_table.iff` (2,709 rows, including 236 `ep3_` and 76 `som_` quests)
- the `ep3_*` (169) and `som_*` (23) conversation string files (MTG)
- 339 `object/mobile/ep3` templates

The NGE `questlist` tables have about 60 columns (rewards, level, tier). The stock pre-CU ones have 9. The client
looks columns up by name, so the extra ones should be harmless, but nobody has checked that its column-type parser
(`DataTableColumnType.cpp`: i, f, s, c, h, p, b, e, z) accepts every NGE column. The safe choice is to compile
stock-shaped tables, as `ep3_trando_herald` is, with Stardust's `tab_to_iff.py`.

**Packed map or delta map?** Stardust found by testing that its client treats the journal map as a packed map, so
every change must resend the whole map. The Ninja source models it as a normal delta map. Sending the whole map is
safe in both cases: a repeated ADD just sets the row again.

**Fallback without the journal** (if the tables are not shipped):
- Every quest still works. You see:
  - the NPC conversations
  - waypoints in the datapad (Stardust's `journal.lua` adds them and removes them as a quest advances)
  - system messages for task updates (`@quest/quests:task_complete` and the quest's own strings)
- You lose the quest's journal entry and the counter and timer lines.
- The 45 Mining Field Marker quests still need their rows in `quests.iff` on the server, or they cannot be
  activated.

**A test that needs no client changes:** `ep3_trando_herald` is already in the stock client: its tables, CRC row and
strings. Port the journal C++ fix, grant this quest from a test screenplay, and check that the journal shows it,
updates its counter and keeps rows that were added earlier.

## 4. Dungeons: separate zones or one terrain

| | Stardust | SWG Ghosts | Us today |
|---|---|---|---|
| Kashyyyk | 7 zones (main + 6 instance zones). Zone-gate doors (`thm_kash_zonegate_door_simple`) call `switchZone`. Tree elevators in Kachirho are doors that teleport. Rryatt is one native buildout copy (the first of 24). | One custom terrain. 12 tree-level teleporters (radial menu on a door, `switchZone` to another height). Interiors go to the shared `dungeon2` zone. | Main zone in a sandbox. The 6 instance zones have converted terrains (MTG 0014) and snapshots in `DevKit/mods/kashyyyk`, ids 0xC10000-0xC60000. They have no server setup. |
| Mustafar | One zone. Instance areas are off-map parts of the same terrain, entered by teleport. Pools of 8-12 copies each; groups of up to 8 players, a 1-hour limit, a sweep frees empty copies. | One MTG terrain, SoM lairs, an HK army screenplay | One zone, with the **first copy** of each instance area in the main snapshot (closed off by no-spawn regions) |

**Cost for us**
- **Kashyyyk, Stardust style.** Each instance zone needs a `planet_manager` table, a regions file, a `ZonesEnabled`
  line and the client terrain (already in `kashyyyk.tre`).
  - No coordinates change, because our snapshots come from the same SOE buildout tables Stardust's scripts were
    written against.
  - Each zone adds a terrain (about 1 MB packed; north/south dungeons 50-115 KB), a snapshot and a zone thread
    pool. Memory per zone has not been measured. Measure server memory in a sandbox before and after enabling
    one zone.
  - Zones can be turned on one at a time. Kachirho, Trando and Avatar need `kashyyyk_main` and
    `kashyyyk_pob_dungeons`. Forest and Myyydril add `kashyyyk_dead_forest`. Etyyy adds `kashyyyk_hunting`.
- **Kashyyyk, Ghosts style** (one terrain): would mean moving every instance area into the main terrain or into
  `dungeon2`, and shifting every coordinate in about 140 Stardust quest files. **Not worth it** now that the
  snapshots exist. Ghosts' teleporter radial is the same idea as Stardust's tree doors; use Stardust's.
- **Mustafar:** no new zones. Change the pools to one copy each (the ones in our snapshot). For a solo player that
  is enough; with two groups at once, the second waits.
- **Ids:** both planets need an id map from Stardust's ids (legacy `.ws` and native buildout) to ours (0xC0xxxx,
  0xC8xxxx).
  - No converter script is in DevKit; the buildout conversion was a one-off.
  - A small DevKit command can match objects by template and position (cells by parent and cell index). Its
    output replaces `MustafarBuildout.objects`, the pool building lists and the zone-gate ids.
  - Check that our Rryatt snapshot is the same copy Stardust uses (the first, x-3908 y+3114).

## 5. Port plan (ranked)

Effort: S = a day or less, M = a few days, L = a week or more. The owner installs zones and TREs; nothing here
changes the live server without that step.

**Status 2026-12-11** (sandbox only, not live):

- **Step 1, code done.** The C++ and `managers/quest/journal.lua` are in. `journal_mirror.lua` is not ported yet,
  because it is quest content.
  - Two deviations from Stardust:
    - The counter and timer use the pre-CU ids and layouts, 0x440 and 0x441, from the client reconstruction.
      Stardust's NGE ids are 0x441 and 0x444.
    - The whole-map send first advances the map's update counter by the entry count. This keeps it correct if the
      client applies the view as an ordinary delta map, which is how the reconstruction reads it.
  - A clear sends a DROP delta and then the whole map.
  - GM aid: `/script journal <activate|task|completetask|complete|clear|counter|timer|show> <quest> ...`.
  - Test: `DevKit/scenarios/quests/journal.json`, 10 of 10 passed, and the journal survives a relog.
  - Not checked yet: how the journal looks in the real client. That is the owner's check.
  - **Deploy separately.** The journal C++ (commit `a905254dd2`) is **not** part of the planet bundle. It changes
    PlayerObject for every player, so it ships on its own, with its own backup and the owner's real-client check.
- **Step 3, tool done.** `swg idmap match` and `swg idmap rewrite` in DevKit.
  - **Kashyyyk main:** Stardust's legacy ids are MTG's `kashyyyk_main.ws`. All 1,318 of them map onto our
    snapshot, at distance 0.
  - **Mustafar:** the native buildout ids follow Stardust's rules. All 85 ids in `MustafarBuildout.objects` are
    reproduced and map onto ours. All 3,760 of our objects match the first copy of each area.
  - **Rryatt:** our snapshot is the first copy, areas 0-3 at x-3908 y+3114. All 1,709 objects match.
  - The rewritten id tables come with each quest port. They are not committed.

| Rank | Step | Effort | Depends on | Take | Leave |
|---|---|---|---|---|---|
| 0 | Install Kashyyyk main and Mustafar (already built and sandbox-tested) and look at them in the real client | owner | - | - | - |
| 1 | **Journal C++ and Lua.** `c37448f26` (whole-map send) and the counter/timer part of `c5a4214b6` (two packet headers, three Lua methods). Add `managers/quest/journal.lua` and `journal_mirror.lua`. Test with the stock `ep3_trando_herald`. | S | - | the journal fix, the counters, the two Lua modules | mission and bounty journal (M, later), `ObserverEventType` mission events |
| 2 | **Client quest pack** (`nge_quests.tre`, DevKit mod). Covers: `questlist`/`questtask` for `ep3_*` and `som_*`; a CRC table (stock + MTG rows; `swg tre` already writes CRC tables); `quest/ground` and conversation strings; 45 `quests.iff` rows. The server needs the `questtask` tables too, in a server TRE or as loose files. | M | 1 | Stardust's `tools/quest_tables` scripts (AGPL; credit them) | committing SOE tables into git (Stardust doesn't either) |
| 3 | **Id map tool** (template + position match) and the rewritten id tables | S-M | - | the method | Stardust's native buildout loader |
| 4 | **NPCs, objects and loot for Mustafar.** Covers: `custom_content/som` (232); SoM loot (77 items, 14 groups); about 80 missing object templates (`item/som`, `loot/mustafar`, `dungeon/mustafar`); client mobile templates from MTG. Retune NPC stats to our combat (Stardust ported SD-2 combat). | M | 0 | templates, loot tables, names | SD-2 combat values, their armour/crafting caps |
| 5 | **SoM overworld quests**: Mensix, story arc prelude and chapters, Kenobi spine, HK history, historian, shards, miners, trophy and bounty hunts, Storm Lord, Mining Field Markers | M | 1-4 | all 29 quest scripts and 32 conversation handlers | the 8 removed level checks (decide per quest), 14 BBY faction text |
| 6 | **Mustafar instances and finale**: `mustafar_instances.lua` with one copy per pool, dungeon population, Old Republic facility, Sher Kar lair, droid factories, valley battlefield (droid army) and volcano (HK-47) | M-L | 3, 5 | the pool/teleport model, SOE spawn tables, wave scripts | 8-copy pools; possibly the daily lockout; retune 8-player encounters for solo plus companions |
| 7 | **Kachirho and Trando** (`kashyyyk_main` + `kashyyyk_pob_dungeons` for the Avatar platform): Kachirho quests, Trando arc, Avatar platform, static NPCs, population, tree elevators | M-L | 1-3; `custom_content/ep3` (365), Kashyyyk loot (147 + 43), about 90 object templates (46 are already in `DevKit/mods/kashyyyk/server`); POB switchZone fix read | quests, population, tree doors | Stardust's Kashyyyk space content |
| 8 | **Dead Forest and Myyydril** (`kashyyyk_dead_forest` zone): forest epics (42), Myyydril caverns (30 + 6 world scripts), zone gate | L | 7 | all | - |
| 9 | **Etyyy hunting grounds and Rodian hunters** (`kashyyyk_hunting` zone): 58 + 11 quests, hunting licence gate | L | 7 | all | the most OPEN items (35 files): check them against SOE's `.qst` first |
| 10 | **Rryatt Trail** (`kashyyyk_rryatt_trail` zone): mastery levels, Krepauk quests, Rroot | M | 7, id check | quests, NPCs | native-buildout-only loading (we have the `.ws`) |
| 11 | **North and south dungeons** (arena, slave camp, Bocctyyy, Monster Island) | M | 7 | when wanted | - |

**General rules for every step**
- Take systems, quest logic, NPC placements and data that come from SOE's files. Leave Stardust's 14 BBY edits:
  Separatist Remnant swaps, removed Rebel spawns, Imperial-only faction rewards where SOE gave a choice, and their
  combat and skill rules.
- Keep the AGPL-3.0 headers in every ported file. Credit "Stardust 3 (levarrishawk/Stardust-3, AGPL-3.0)" with the
  commit in the planet docs' Sources section, as KASHYYYK.md and MUSTAFAR.md already do.
- Port by file, not by merge. Stardust's fork base (upstream 2026-06-01) diffs cleanly against ours, but 42 of the
  C++ files it changed are also changed by Solo. The quest work needs only the few listed in section 2.
- Each quest needs its own sandbox test: grant, every task, the reward, and a relog. Stardust notes that a cleared
  journal row needs a relog to go away.

## 6. Sources

- Stardust 3: github.com/levarrishawk/Stardust-3, branch `unstable`, HEAD `97fceed36` (2026-12-10), fork point
  `694c0c5d4`. Blobless sparse clone in the session scratchpad (`sd3/`).
  - Journal: `22d93f89b` (journal.lua), `59b308ea1` (Mustafar mirror), `7fe621543` (quest table compiler),
    `c5a4214b6` (counters, timers, missions), `d5a4481ca`, `c37448f26` (whole-map send).
  - Mustafar quests: `80215a6a3`, `f828944e6`; `28565ad0d` and `2808667fd` (`quest_manager.lua` ids 188-232).
  - Other: POB switchZone crash `80b256640`.
  - Docs: `MMOCoreORB/doc/MustafarBuildoutAudit.md`, `NGEBuildoutCompatibility.md`, `RryattSingleInstanceMigration.md`,
    `tools/quest_tables/README.md`.
- Our server: `SWGEmu-Solo/MMOCoreORB`, HEAD `3b18ee9305`. Solo changes are `403893d9b9..HEAD` (116 commits,
  140 C++ files) plus 31 uncommitted C++ files; listed in `docs/baseline/SOLO-CHANGES.md`. Journal code:
  - `src/server/zone/objects/player/PlayerObjectImplementation.cpp:3201-3585`
  - `LuaPlayerObject.cpp:56-65`
  - `variables/PlayerQuestData.h`
- Client source: `ClientBuild/swg-ninja-client/src`:
  - `client/swgUserInterface/datapad/SwgCuiQuestJournal.cpp`
  - `client/game/datapad/QuestJournalManager.cpp`
  - `shared/game/packaging/QuestManager.cpp`, `Quest.cpp`, `QuestTask.cpp`
  - `client/game/object/PlayerObject.cpp` (`m_quests`)
  - `client/game/player/PlayerCreatureControllerMessages.cpp` (0x440, 0x441)
  - `shared/utility/DataTableColumnType.cpp`
- Client and library TREs (DevKit `swg tre find` / `show`):
  - stock `patch_13_00`/`patch_14_00` `datatables/questlist|questtask/quest/*`, `misc/quest_crc_string_table.iff`
    (patch_14_00), `datatables/player/quests.iff` (patch_11_03)
  - library: SWG Source `patch_27/30/33_shared_00.tre` (ep3/som quest tables), `mtg_planets.tre` (conversation
    strings), `mtg_patch_019.tre` (CRC table), `mtg_patch_013_configurable_02.tre` (quests.iff)
- SWG Ghosts: `Reference Library/ghosts-deep-dive/03-world-content.md` (Kashyyyk teleporters, Mustafar SoM lairs,
  `dungeon2`).
