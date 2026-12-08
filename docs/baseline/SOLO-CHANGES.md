# SWGEmu-Solo: changes from stock Core3

This is a factual list of every intentional difference between this checkout (branch `solo-sandbox-edits`) and stock
Core3. It exists so that future work, upstream merges and rebalances do not undo them by accident (GOALS.md goal 13,
"protected gameplay baseline", first milestone).

How it was built (2026-12-06): stock is everything up to and including commit `403893d9b9` (upstream Core3 merges).
Every commit in `git log --reverse 403893d9b9..HEAD` (51 commits, `bd4f181b92` onward) was read diff by diff. Values
below come from the diffs, not from commit titles. Paths are relative to the repository root; `bin/` means
`MMOCoreORB/bin/` and `src/` means `MMOCoreORB/src/`.

**Status: not reviewed.** The owner has not yet said which of these items are approved rules. Until then, treat
every line as "intended by the commit that made it", not as a protected rule.

The "Test" column names a DevKit scenario (`DevKit/scenarios/<name>.json`) that exercises the change, or "none".
"partial" means the scenario touches the feature but does not check the number.

---

## 1. Progression and XP

| Change | Main files | Commit | Test |
|---|---|---|---|
| Global XP multiplier 1.0 -> 7.0 (`globalExpMultiplier`) | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| Group XP multiplier 1.2 -> 3.0 (`groupExpMultiplier`) | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| XP caps for every XP type x10 (hard-coded `getXpCap() * 10` in `updateXpLimits`) | `src/server/zone/managers/skill/SkillManager.cpp` | b7e4a65475 | none |
| Skill points 250 -> 11,250 (`skillPoints`); the same 11,250 is hard-coded as `totalSkillPointsWasted` in `awardSkill` and `surrenderSkill` | `bin/scripts/managers/player_creation_manager.lua`, `src/server/zone/managers/skill/SkillManager.cpp` | 64e7077d9e, 0d21b75eb5 | ground/skills (partial) |
| Starting cash 100 -> 10,000 (`startingCash`), bank 1,000 -> 100,000 (`startingBank`) | `bin/scripts/managers/player_creation_manager.lua` | 64e7077d9e | none |
| Characters online per account 2 -> 10 (`onlineCharactersPerAccount`) | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| One-character-per-hour creation limit off; on only if `Core3.CharacterCreationCooldown` (seconds) is set; its warning box is hidden too | `src/server/zone/managers/player/creation/PlayerCreationManager.cpp` | d76e745edf | none |
| Veteran reward milestones 90,180,...,1080 days -> 1,2,...,12 days (`veteranRewardMilestones`); additional milestone every 360 -> 1 day (`veteranRewardAdditionalMilestones`); every reward `oneTime = true` -> `false` | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| Stat migration allowed on tatooine, corellia, dantooine, dathomir, endor, lok, naboo, rori, talus, yavin4 (stock: tutorial only, or privileged) | `src/server/zone/objects/creature/commands/RequestSetStatMigrationDataCommand.h` | 35d88c7f7b | none |
| Guild minimum members 2 -> 1 (`RequiredMembers`) | `bin/scripts/managers/guild_manager.lua` | 64e7077d9e | none |
| Message of the day replaced with a neutral welcome line | `bin/conf/motd.txt` | d76e745edf | none |

## 2. Professions and class tuning

### Entertainer and Medic buffs
| Change | Main files | Commit | Test |
|---|---|---|---|
| Player buff strength: `performanceBuff` 1,100 -> 4,500, `medicalBuff` 2,200 -> 4,500 | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| Buff duration: `performanceDuration` and `medicalDuration` 7,200 s -> 172,800 s (48 h) | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |

### Medic / Doctor
| Change | Main files | Commit | Test |
|---|---|---|---|
| Medical XP now granted for healing, curing, enhancing and tending yourself and pets (stock: none) | `src/server/zone/objects/creature/commands/{CurePack,HealDamage,HealEnhance,HealState,HealWound,Tend}Command.h` | 9f7b04ba2c | none |

### Scout / Ranger
| Change | Main files | Commit | Test |
|---|---|---|---|
| Camp XP x5 (`soloCampXpMultiplier = 5`, applied after the visitor bonus) | `src/server/zone/objects/area/CampSiteActiveAreaImplementation.cpp` | a8e5d109a2 | none |
| Trapping XP level x15 -> level x45 (thrown traps and droid trap module) | `src/server/zone/objects/creature/events/ThrowTrapTask.h`, `DroidTrapTask.h` | b2a5c226d8 | none |

### Creature Handler
| Change | Main files | Commit | Test |
|---|---|---|---|
| Combat XP divided by `max(1, activePets / 2)` instead of by the number of active pets | `src/server/zone/managers/player/PlayerManagerImplementation.cpp` | c6f548b460 | none |
| Pet count and level limits: see section 9 | | | |

### Bio-Engineer
| Change | Main files | Commit | Test |
|---|---|---|---|
| DNA sampling: +20 to the sample roll; great success above 65 (was 75); critical failure below 2 (was 5); failure threshold 35+mod -> 20+mod; aggro needs +25 more and the always-aggro floor 5 -> 2; XP x2; quality roll +15 | `src/server/zone/objects/creature/events/SampleDnaTask.h` | 0eff94c881 | none |

### Image Designer
| Change | Main files | Commit | Test |
|---|---|---|---|
| Designing yourself gives full XP (stock: half) | `src/server/zone/objects/player/sessions/ImageDesignSessionImplementation.cpp` | 35d88c7f7b | none |

### Smuggler (slicing)
| Change | Main files | Commit | Test |
|---|---|---|---|
| Wrong cable / wrong step can be rescued by skill: 10/20/35/50/65% for slicing skill 1-5 (stock: always fails) | `src/server/zone/objects/player/sessions/SlicingSessionImplementation.cpp` | dbd7ffc3df | none |
| Slicing XP: container 250 -> 500, terminal 100 -> 250, weapon 250 -> 500, armor 250 -> 500, base 1,000 -> 1,500 | same | dbd7ffc3df | none |
| A failed weapon or armor slice no longer marks the item as sliced (it can be tried again) | same | dbd7ffc3df | none |
| Weapon/armor slicing ends with a choice: random, damage or speed (weapons); random, effectiveness or encumbrance (armor) | `SlicingSessionImplementation.cpp`, `SlicingSession.idl` | 2818d6a24a | none |

### Squad Leader
| Change | Main files | Commit | Test |
|---|---|---|---|
| Group abilities usable without a group if the player has `outdoors_squadleader_novice` | `src/server/zone/objects/creature/commands/SquadLeaderCommand.h` | 0144ea6415 | none |
| Solo effects: Rally buffs the leader (+50 weapon accuracy mod, +30 ranged/melee defense); Retreat and Steady Aim apply to the leader; Form Up clears the leader's dizzy and stun; Boost Morale clears all the leader's wounds and battle fatigue | `RallyCommand.h`, `RetreatCommand.h`, `SteadyaimCommand.h`, `FormupCommand.h`, `BoostmoraleCommand.h` | 0144ea6415 | none |
| Squad Leader XP for solo command use: Rally 150, Boost Morale 100, Steady Aim 100, Volley Fire 100, Retreat 75, Form Up 50 (none while grouped) | `SquadLeaderCommand.h` (`awardSquadLeaderXP`) and the commands above | 0144ea6415 | none |
| Group cost modifier `1 + size/20` -> `1 + size/40`; solo modifier 0 -> 1.0. Group Retreat and Steady Aim now include the leader | `SquadLeaderCommand.h`, `RetreatCommand.h`, `SteadyaimCommand.h` | 0144ea6415 | none |
| Volley Fire: HAM cost multiplication fixed (whole cost x modifier), returns an error when the attempt fails | `VolleyFireCommand.h` | 0144ea6415 | none |

## 3. Jedi

| Change | Main files | Commit | Test |
|---|---|---|---|
| FRS costs to 0: `baseMaintCost` 100, `requestDemotionCost` 2,000, `voteChallengeCost` 1,000, `missedVotePenalty` 100 | `bin/scripts/managers/jedi/frs_manager.lua` | 64e7077d9e | none |
| Same-account voting and challenging allowed (`sameAccountEnclaveRestrictions` 1 -> 0) | `frs_manager.lua` | 64e7077d9e | none |
| Player cap per FRS rank (4th column of `lightRankingData`/`darkRankingData`) 10/9/8/11/1 -> 100 for every rank, novice included | `frs_manager.lua` | 64e7077d9e, 69604eb4e3 | none |
| FRS XP for a non-Jedi win 0 -> 500 at every rank (`frsExperienceValues` "nonjedi_win") | `frs_manager.lua` | 64e7077d9e | none |
| Visibility: terminal threshold 1,500 -> 4,000, falloff 100 -> 500, decay 21 -> 3 days, tick 60 -> 15 min, PvP divisor 18 -> 36 | `bin/scripts/managers/jedi/visibility_manager.lua` | 64e7077d9e | none |
| Village phase length 3 weeks -> 3 days (`VILLAGE_PHASE_DURATION`) | `bin/scripts/screenplays/village/village_jedi_manager_township.lua` | 69604eb4e3 | none |
| Lightsaber crystal stats fixed at the top of the range: force crystal damage 50, HP 1,500, no HAM sacrifice, speed -0.6, force cost -9.9, wound 4; Krayt pearl damage 100, HP 2,500, no sacrifice, speed -1.5, force cost -10, wound 5 (`jediCrystalStats`) | `bin/scripts/managers/loot_manager.lua` | 5a084b6f38 | none |

## 4. Loot

| Change | Main files | Commit | Test |
|---|---|---|---|
| Each corpse rolls its loot collection 3 times (`extraLootRolls = 3`) | `src/server/zone/managers/loot/LootManagerImplementation.cpp` | 64e7077d9e | none |
| Rarity: `yellowChance` 1,000 -> 50, `exceptionalChance` 100,000 -> 100, `legendaryChance` 1,000,000 -> 200, `levelChance` 100 -> 300 | `bin/scripts/managers/loot_manager.lua` | 5a084b6f38 | none |
| Skill mods on loot 1 in 1,000 -> 1 in 20 (`skillModChance`) | `loot_manager.lua` | 5a084b6f38 | none |
| Random DoT weapons fixed at the best value: strength 100, duration 120, potency 75, uses 25,000 | `loot_manager.lua` | 5a084b6f38 | none |
| Junk value modifier 5 -> 10 (`junkValueModifier`) | `loot_manager.lua` | 5a084b6f38 | none |
| `/loot all` or `/loot area` loots every dead AI corpse you own within 32 m | `src/server/zone/objects/creature/commands/LootCommand.h` | b7e4a65475 | none |

## 5. Missions

| Change | Main files | Commit | Test |
|---|---|---|---|
| Mission limit 2 -> 10 (one bounty mission rule kept) | `src/server/zone/managers/mission/MissionManagerImplementation.cpp` | f1d9fa5ef8 | none |
| Destroy mission distance: base 1,000 -> 500, difficulty factor 0 -> 10, random 1,000 -> 500, difficulty random 0 -> 5 | `bin/scripts/managers/mission/mission_manager.lua` | f1d9fa5ef8 | none |
| Destroy mission reward: base 0 -> 2,500, difficulty factor 375 -> 1,000, random 0 -> 1,500, difficulty random 15 -> 250 | `mission_manager.lua` | f1d9fa5ef8 | none |

## 6. Crafting and factories

| Change | Main files | Commit | Test |
|---|---|---|---|
| Experimentation points = skill / 2 (stock: / 10) | `src/server/zone/objects/player/sessions/crafting/CraftingSessionImplementation.cpp` | d8002c092b | none |
| Prototype and practice timers 0 (complexity x2 -> x0: instant) | same | d8002c092b | none |
| Factory run time per item complexity x8 -> complexity / 2 | `src/server/zone/objects/installation/factory/FactoryObjectImplementation.cpp` | 7b3b959444 | none |
| Factory crates of 2-999 items raised to 1,000 | same | fbf86781ce | none |
| A companion within 12 m adds 1/4 of its assembly and experimentation skill mods to the crafter (`CRAFTING_ASSIST_SHARE = 4`, `CRAFTING_ASSIST_RANGE = 12`) | `CraftingSessionImplementation.cpp`, `src/server/zone/managers/crafting/CraftingManagerImplementation.cpp`, `.../labratories/SharedLabratory.cpp` | d76e745edf | none |

## 7. Resources

| Change | Main files | Commit | Test |
|---|---|---|---|
| Starting resource spawn list replaced several times; current file holds 595 "P-" resources (one per resource type, maximum applicable attributes) plus 484 ordinary resources | `bin/scripts/managers/resource_manager_spawns.lua` | bd4f181b92, d8002c092b, d4a3036255, 69604eb4e3, 60c2e3f309, ef013aac83 | none |
| A companion within 10 m with Gather on and surveying skill takes its own sample of the resource you sampled (same rules as a player, its own skill); surveying XP goes to its character | `src/server/zone/managers/resource/resourcespawner/ResourceSpawner.cpp`, `SampleResultsTask.h` | d76e745edf | none |
| `getRandomHistoricalResourceSpawn()` added for the simulated bazaar (skips "P-" resources) | `src/server/zone/managers/resource/ResourceManagerImplementation.cpp` | 8edb91c64e | none |

## 8. Cities, lots, housing and structures

| Change | Main files | Commit | Test |
|---|---|---|---|
| Player lots 10 -> 200 (`maximumLots`) | `src/server/zone/objects/player/PlayerObject.idl` | c1e38453aa | none |
| Citizens per city rank {2,4,6,8,10} -> {1,1,1,1,1} (`CitizensPerRank`) | `bin/scripts/managers/city_manager.lua` | 5a084b6f38 | none |
| Per rank: decorations 10 -> 25, trainers 3 -> 10, mission terminals 3 -> 10 | `city_manager.lua` | 5a084b6f38 | none |
| City maintenance x0.3 (`maintenanceDiscount` 1.0 -> 0.3) | `city_manager.lua` | 5a084b6f38 | none |
| Stronghold specialization cost 150,000 -> 150, and adds +25 to sample size, sample rate, assembly, medical rating, cloning, experimentation, missions and entertainer | `city_manager.lua` | 5a084b6f38 | none |
| Mayors can recruit Doctor Droid, Dancer and Musician buffers as city trainers (menu ids 33-35), also indoors; removal limited to registered city trainers | `src/server/zone/managers/city/CityManagerImplementation.cpp`, `.../commands/sui/RecruitSkillTrainerSuiCallback.h`, `.../components/TrainerMenuComponent.cpp`, `bin/scripts/object/mobile/21b_surgical_droid.lua`, `dressed_diva_human_female_01.lua` | 3c61917c91 | none |
| 27 post-14.1 player houses (ID houses: AT-AT, Jabba's, Jedi, Sith, YT-1300, Yoda, sandcrawler and others) with deeds and schematics; `bottom_house_assets.tre` and `top_house_assets.tre` added to `TreFiles` | `bin/scripts/custom_scripts/object/post14_houses/`, `bin/conf/config.lua` | e1d1847e40, 90548e4550 | none |
| GCW: base vulnerability every 48 h -> 12 h (`vulnerabilityFrequency`), slice cooldown 120 -> 30 s, bases per player 3 -> 10 | `bin/scripts/managers/gcw_manager.lua` | 64e7077d9e | none |

## 9. Pets, mounts, vehicles and Creature Handler

| Change | Main files | Commit | Test |
|---|---|---|---|
| Stored creature pets 2, faction pets 3, droids 5, vehicles 3, ships 3 -> 50 each (`baseStored*`) | `bin/scripts/managers/player_manager.lua` | 0d21b75eb5 | none |
| Taming: max pet level fixed at 1,000 and max active pets at 10 (stock: `tame_level` and `keep_creature` skill mods) | `src/server/zone/managers/creature/CreatureManagerImplementation.cpp` | 559d6d0fe0 | none |
| Calling pets: creature pets 10 active, level 1,000 for everyone (stock: 1 and level 10, or the CH skill mods); faction pets 3 -> 10 | `src/server/zone/objects/intangible/PetControlDeviceImplementation.cpp` | 559d6d0fe0 | none |
| All 8 mount types: run speed 9, gallop x1.5, gallop 300 s, cooldown 180 s (`mountSpeedData`; stock varied, e.g. bantha 7 / 1.286 / 165 / 680) | `bin/scripts/managers/pet_manager.lua` | 64e7077d9e | none |
| Vehicle call delay 15 s -> 3 s | `src/server/zone/objects/intangible/VehicleControlDeviceImplementation.cpp` | 7b3b959444 | none |

## 10. Travel

| Change | Main files | Commit | Test |
|---|---|---|---|
| Shuttle away 300 -> 30 s, starport away 60 -> 15 s, both landed 120 -> 240 s | `bin/scripts/managers/planet/planet_manager.lua` | 64e7077d9e | none |

## 11. Vendors and NPC services

| Change | Main files | Commit | Test |
|---|---|---|---|
| Dancer buffer and musician buffer NPCs in 16 cantinas (tatooine 4, naboo 6, corellia 4, talus 2), including Mos Eisley and Bestine | `bin/scripts/custom_scripts/screenplays/events/{dancer,musician}_buffer_spawns.lua` | 41239847b3, b3af4d780a, 6a01dc0ee1, d76e745edf | gm/cantina-buffers |
| Buffer service tiers: 2,000 cr = +750 all HAM for 2 h; 7,500 cr = +1,500 for 4 h; 25,000 cr = +3,000 for 8 h plus 25% run speed for 2 h (`enhanceCharacterTier`) | `bin/scripts/custom_scripts/mobile/conversations/handlers/{dancer,musician}_buffer_conv_handler.lua`, `src/server/zone/managers/player/PlayerManagerImplementation.cpp` | 6a01dc0ee1 | none |
| Players can /watch and /listen to the AI buffers (they have no PlayerObject; buff accumulation skipped) | `PlayerManagerImplementation.cpp`, `src/server/zone/objects/player/sessions/EntertainingSessionImplementation.cpp` | 6a01dc0ee1 | none |
| Musician buffer plays area music from a jukebox/omni-box source and uses the nalargon; Lua helpers `startDance`, music playback | `bin/scripts/custom_scripts/...musician_buffer*`, `src/server/zone/objects/creature/LuaCreatureObject.cpp` | b3af4d780a, cd6d86ca1b, cd87025afb | none |
| Doctor droid "Medix-01" (Tatooine): free wound and battle fatigue heal and medical buffs (`enhanceCharacter`) | `bin/scripts/custom_scripts/mobile/conversations/handlers/doctor_droid_conv_handler.lua`, `.../events/doctor_droid_spawns.lua` | 97679699a5, 69604eb4e3 | none |
| GM commands `/server markd` and `/server markm` print spawn lines for entertainer placement | `src/server/zone/objects/creature/commands/ServerMarkdCommand.h`, `ServerMarkmCommand.h`, `ServerCommand.h` | 5605b32a65 | none |
| Jawa market at Mos Eisley (~3,497, -4,945), 11 NPCs spawned at startup | `bin/scripts/custom_scripts/screenplays/jawa_market_spawner.lua` | f12f5bf1d1 | none |
| Structure deed vendor: houses, city structures, factories, harvesters, generators, guild halls, faction HQs, turrets; 25,000 cr each, 27 special (post-14.1) houses at 500,000 | `.../screenplays/structure_deed_vendor.lua` | d5d4ce753a | none |
| Vehicle deed vendor (1,000-1,000,000 cr) and starship/components vendor (~1,000 items, mostly 2,500-250,000 cr) | `.../vehicle_deed_vendor.lua`, `.../starship_vendor.lua` | e958cdd04d | none |
| Crafting supplier (tools, stations; free resource deed 100,000 cr) | `.../crafting_vendor.lua` | 5aaef44233 | none |
| Decor vendor (~270 items, mostly 5,000 cr) and veteran reward vendor (~76 items, mostly 25,000 cr) | `.../decor_vendor.lua`, `.../veteran_reward_vendor.lua` | 71f30fc6e9 | none |
| Weapon/armor vendor (1,000-10,000 cr) and droid vendor (25,000-85,000 cr) | `.../weapon_armor_vendor.lua`, `.../droid_vendor.lua` | ff679e6eb7 | none |
| Consumables vendor (2,500-15,000 cr) | `.../consumables_vendor.lua` | 614d031b11 | none |
| Jawa buyer: buys inventory items (weapon/armor/clothing 100, deeds 500, other 20 cr; resources 1 cr per unit) | `.../jawa_buyer.lua`, `src/server/zone/objects/scene/LuaSceneObject.cpp` | 26e81edc9d, 46160426d7 | none |
| Jawa black market: 10 items every 3 h (`rotationSeconds = 10800`), max 2 each, rare loot 500,000-5,000,000 cr; some items get all resists set to up to 80 (`boostArmorResists`) | `.../jawa_black_market_vendor.lua`, `LuaSceneObject.cpp`, `src/server/zone/objects/tangible/LuaTangibleObject.cpp` | cd0d63bd46 | none |
| Transmog: radial on an inventory wearable copies its look onto the matching equipped item (stats kept); clear option; rename for wearables and weapons | `src/server/zone/objects/tangible/components/WearableObjectMenuComponent.cpp`, `WeaponObjectMenuComponent.cpp`, `.../sui/callbacks/RenameItemSuiCallback.h` | ff44b5dd21, 69604eb4e3 | none |

## 12. Economy (simulated bazaar)

| Change | Main files | Commit | Test |
|---|---|---|---|
| Bazaar max price 20,000 -> 1,000,000 (`MAXBAZAARPRICE`) | `src/server/zone/managers/auction/AuctionManager.idl` | 8edb91c64e | none |
| System listings kept at 6,000 (refill up to 250 at a time, first refill 120 s after start), including up to 300 resource stacks of 10,000 units at 100,000 cr from historical spawns | `src/server/zone/managers/auction/AuctionManagerImplementation.cpp`, `SimulatedBazaarPool.h`, `DelayedBazaarRefillTask.h` | 8edb91c64e | none |
| Simulated buyer purchases eligible player listings: 10,000,000 cr per day server-wide, items up to 250,000 cr, 1,000,000 cr per seller account per day, 5 per template per day; persistent accounting | same, `AuctionItem.idl`, `AuctionsMap*` | 8edb91c64e | none |

## 13. Gambling

| Change | Main files | Commit | Test |
|---|---|---|---|
| All slots and roulette: bets 100-10,000 per target (stock 1-10,000; slots 1-3), applied to existing terminals on load (`SOLO_MIN_BET`, `SOLO_MAX_BET`) | `src/server/zone/objects/tangible/terminal/gambling/GamblingTerminal.idl` | 85319cd6a8 | gambling/roulette, gambling/slots |
| Slots: "000" pays x3 (stock x4), about 91% return; payouts are multiples of the bet; 777 at max bet +1/9 bonus; Bet One adds 100, Bet Max bets 10,000 | `GamblingManager.idl`, `src/server/zone/managers/minigames/GamblingManagerImplementation.cpp` | 85319cd6a8 | gambling/slots |

## 14. Companions (account alts as companions)

| Change | Main files | Commit | Test |
|---|---|---|---|
| Every other character on the account gets a companion device; calling it spawns a stand-in built from that character (looks, skills, gear) | `src/server/zone/managers/companion/AccountCompanionManager.cpp/.h`, `src/server/zone/objects/player/PlayerObjectImplementation.cpp`, `PetControlDeviceImplementation.cpp` | d76e745edf | companion/summon |
| A character can't log in while out as a companion or away on a task | `src/server/zone/packets/zone/SelectCharacterCallback.h` | d76e745edf | none |
| Companions join the owner's and group's fights without a command, use their character's real abilities (role table) and pay HAM for specials like players | `bin/scripts/ai/companion.lua`, `bin/scripts/managers/account_companion_abilities.lua`, `src/server/zone/objects/creature/ai/bt/leaf/CompanionActions.h`, `CombatManager.cpp` | d76e745edf | companion/assist, companion/tank, companion/abilities |
| Behavior settings: fight mode, tank, specials, heal, rest, leash 32/48/64 m, loot, gather | `CompanionSettings.h`, `CompanionSupportTask.h` | d76e745edf | companion/behavior, companion/heal, companion/harvest |
| Gear and inventory window changes the real character | `AccountCompanionManager.cpp` | d76e745edf | companion/gear |
| Companion earns combat XP for its own character, computed like a player's | `PlayerManagerImplementation.cpp` | d76e745edf | none |
| Account companions are not hirelings (no hireling slot), can attack neutrals, and a fallen companion goes home to recover (device kept) | `DirectorManager.cpp`, `CreatureObjectImplementation.cpp`, `TangibleObjectImplementation.cpp`, `InstallationObjectImplementation.cpp`, `AiAgentImplementation.cpp`, `PetManagerImplementation.cpp` | d76e745edf | none |
| Companions travel with you (zone changes, launch/land) and keep up with a mount (speed of rider x1.1) | `PlayerZoneComponent.cpp`, `PlayerSpaceZoneComponent.cpp`, `AiAgentImplementation.cpp` | d76e745edf | companion/keepup |
| Space: a companion aboard works a turret; a pilot companion flies its own wingman ship (Z-95 if none), which the owner's side can't hurt | `CompanionGunnerTask.h`, `CompanionWingmanTask.h`, `ShipAiAgentImplementation.cpp`, `ShipObjectMessage3.h`, `bin/scripts/ship_mobile/ships/account_companion_wingmen.lua` | d76e745edf | companion/gunner, companion/wingman |
| Timed tasks (hunt or survey, 30/60/120/240/480 min): hunt gives about one kill per 4 min, XP `kills x (40 + level x 12)` and creature resources; survey gives `minutes x (10 + surveying/2)` units and `minutes x 15` XP; early recall pays the share done; scale `Core3.AccountCompanions.TaskRewardScale` (default 1) | `AccountCompanionManager.cpp` | d76e745edf | none |
| Companion window: "All companions" radial opens a roster and a per-companion panel | `AccountCompanionManager.cpp` | 7efded0a91 | companion/window |
| `/companion` command (roster, status, call/store by name); the client also needs the `solo_commands` TRE | `src/server/zone/objects/creature/commands/CompanionCommand.h`, `CommandConfigManager.cpp`, `CommandConfigManager4.cpp` | e7023755ad | companion/command |

## 15. Events and holidays

| Change | Main files | Commit | Test |
|---|---|---|---|
| World event runner: data-file events driven by the DevKit through `bin/world_events/queue.txt` and `status.json`; example Tusken raid on Mos Eisley | `bin/scripts/custom_scripts/world_events/world_event_runner.lua`, `.../defs/tusken_raid_mos_eisley.lua` | d76e745edf | events/test-event |
| Life Day camps spawn on the ground (stock heights put Dathomir, Endor and Yavin 4 camps ~5 m underground) | `bin/scripts/screenplays/events/lifeDay.lua` | f87147fcc4 | holidays/life-day |

## 16. JTL / space fixes

| Change | Main files | Commit | Test |
|---|---|---|---|
| Escape pod / ship destruction uses `removeAllPlayersFromShip()` instead of switching players into the same space zone (client crash fix) | `src/server/zone/objects/ship/events/DestroyShipTask.h` | c10f0947be | jtl/escape-pod |
| `repairShipComponentInSlot` implemented: owner pays cash equal to total ship damage (free in god mode) and the ship is fully repaired | `src/server/zone/objects/creature/commands/RepairShipComponentInSlotCommand.h` | 00db87072b | none |
| Hyperspace countdown interrupted (pilot gone, ship stored or destroyed) now clears the hyperspacing flag | `src/server/zone/objects/ship/events/HyperspaceToLocationTask.h` | d76e745edf | jtl/hyperspace-interrupted |

## 17. Living World

| Change | Main files | Commit | Test |
|---|---|---|---|
| Phase A spike (added off, then switched on, then replaced; files kept, include commented out) | `bin/scripts/custom_scripts/living_world/spike/` | d76e745edf, 2cd0d9b422, e740ce78a1 | none |
| Phase B director on for Mos Eisley: 30-resident roster, schedule, cantina and starport venues that wake when a player enters, chat replies and memory; `maxLive = 40`, `tickSeconds = 30`, `wakeGraceSeconds = 120` | `bin/scripts/custom_scripts/living_world/{config,director,schedule,lw_mobiles}.lua`, `rosters/`, `venues/`, `chat/` | e740ce78a1 | living_world/cantina |

## 18. Save and recovery

| Change | Main files | Commit | Test |
|---|---|---|---|
| SIGTERM/SIGINT trigger a clean shutdown with a full save; a second signal exits at once | `src/main.cpp`, `src/server/ServerCore.cpp/.h` | d76e745edf | none |
| Console reader backs off 1 s on stdin EOF (no full core spin under nohup/systemd) | `src/server/ServerCore.cpp` | d76e745edf | none |
| Backup and restore documentation | `docs/recovery/BACKUP-AND-RESTORE.md` | d76e745edf, f87147fcc4 | none |

## 19. Build and tooling

| Change | Main files | Commit | Test |
|---|---|---|---|
| `-Werror` off by default (`ENABLE_ERROR_ON_WARNINGS` ON -> OFF) | `MMOCoreORB/CMakeLists.txt` | c7e425289c | none |
| TRE path `/home/swgemu/Desktop/SWGEmu` -> `/home/swgemu/tre` (`TrePath`) | `bin/conf/config.lua` | bd4f181b92 | none |
| core3client test client: play actions, event parsing, TeleportAck, zone connect changes, SUI matching, speaker regex | `src/client/actions/PlayAction.cpp`, `src/client/play/`, `src/client/zone/ZonePacketHandler.cpp`, `ConnectToZoneAction.cpp` | d76e745edf, f87147fcc4, e740ce78a1 | all scenarios use it |
| Design docs: banking, businesses, Living World spec, TCG research, companion window | `docs/` | d76e745edf, 85319cd6a8, 7efded0a91, e7023755ad, 2cd0d9b422, 58406256ce | n/a |

---

## Bugs or unclear

1. Skill points 11,250 live in three places (`skillPoints` in `player_creation_manager.lua`, and hard-coded twice in `SkillManager.cpp`). Change one alone and every skill change "fixes" the player's points with a mismatch error. 64e7077d9e, 0d21b75eb5.
   **Fixed 2026-12-08 (Claude):** a fourth copy, the on-load check in `CreatureObjectImplementation.cpp`, still said the stock 250, so every restart cut characters past 250 points off from learning skills. It now says 11250; the Solo Manager's Save rewrites all the C++ copies from its setting. 05ebe819f2; tests `server/skill-points-*`; `docs/server/SERVER-DEEP-DIVE.md` section 1.
2. Pet limits are hard-coded in C++ (`maxPets = 10`, `maxLevelofPets = 1000`); the `keep_creature`/`tame_level` skill mods are ignored, and non-Creature Handlers can also call 10 creature pets of any level. Unclear if intended. `CreatureManagerImplementation.cpp`, `PetControlDeviceImplementation.cpp`, 559d6d0fe0.
3. `/loot all` on one corpse is gone (`lootAll = false`); "all" now means area loot. `LootCommand.h`, b7e4a65475.
4. Two `jawa_market_spawner.lua` files define `JawaMarketSpawner`; only `screenplays/jawa_market_spawner.lua` is included. The `screenplays/events/` copy (spawn table, debug prints) is unused. `screenplays.lua` repeats the "--Jawa Market Startup Spawner" comment. f12f5bf1d1, 69604eb4e3.
5. ef013aac83 says "one perfect resource for each resource type", but `resource_manager_spawns.lua` holds 595 "P-" resources plus 484 ordinary ones (470 types appear twice).
6. FRS rank cap was first set to -1 (open seats = cap - players, so negative), then 100; the 69604eb4e3 message calls it "100 points". `frs_manager.lua`, 64e7077d9e, 69604eb4e3.
7. Factory comment says "75% faster" but complexity x8 -> /2 is about 94% faster. `FactoryObjectImplementation.cpp`, 7b3b959444.
8. Black market comment says "TEST VALUE: 120 seconds"; the value is 10800. `jawa_black_market_vendor.lua`, cd0d63bd46.
9. Doctor droid has a player-visible "show_location" option that prints spawn lines (a dev aid). `doctor_droid_conv_handler.lua`, 97679699a5.
10. `repairShipComponentInSlot` reads a slot argument but repairs the whole ship. 00db87072b.
11. AI buffer detection falls back to hard-coded NPC names (Vessa Talorin, Roxy McDances, Rinna Valen, Mira Sol). `PlayerManagerImplementation.cpp`, 6a01dc0ee1.
12. `Core3.CharacterCreationCooldown` and `Core3.AccountCompanions.TaskRewardScale` are not in `config.lua`; only code defaults apply. d76e745edf.
