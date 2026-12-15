# CU/NGE content: what we have, what we don't

Claude, 2026-12-14, updated 2026-12-15 (owner: "keep going like we have been and note down what we have and dont have"). One page to
keep current as batches ship. Details and test evidence for each line are in GOALS.md goal 7 and each mod's
`DevKit/mods/<mod>/README.md`. Raw template counts: [CU-NGE-GAP-PASS-2026-12-13.md](../content/CU-NGE-GAP-PASS-2026-12-13.md).

## Rule: keep the condensed TRE stack

Since 2026-12-14 17:52 the server and all 3 clients mount **9 `solo_*` layers** instead of 41 per-mod TREs
(`DevKit/mods/LAYERS.toml`, plan: [CUSTOM-TRE-REORG-PLAN.md](../content/CUSTOM-TRE-REORG-PLAN.md)). Owner wants it to
stay that way. So every new batch:

- is a mod folder in `DevKit/mods/<mod>/` (the working copy and its own `.tre` for tests), **not** a new mounted TRE;
- is added to the right layer in `LAYERS.toml` (first as `pending`, then moved to `mods` when the owner OKs the install);
- goes live by `swg tre layers build` + `swg tre layers check` (0 unexpected) + `swg tre cutover apply --live`, which
  swaps the changed layer(s) and `solo_index.tre`. New layers only if no existing one fits (none needed so far).

## Have: live (in the 9 layers)

| Layer | Mods | What players get |
|---|---|---|
| `solo_core` | solo_economy | economy strings and tables |
| `solo_decor_collections` | nge_decor, nge_tcg, nge_tcg_decor2, nge_tcg_decor3, nge_tcg_npcs, nge_tcg_capacity, nge_som_decor, nge_house_signs | ~500 NGE decor, 211 TCG decor, 28 TCG statues/props, 10 vendor contracts + 13 greeters, 3 house-capacity items, stage backdrops + Mustafar decor/trophies, 15 event house signs |
| `solo_items_gear` | nge_weapons, nge_armor, nge_wearables, nge_tcg_items, nge_creature_loot, nge_tusken_loot | 311 weapons, 355 armor (23 sets), 162 clothing, 39 TCG buff/consumable/pet/ITV items, 109 creature junk loot, 6 heroic Tusken items. All with pre-CU stats |
| `solo_vehicles_mounts` | barc_speeder, nge_speeders, nge_vehicles, nge_vehicles3, nge_mounts, nge_pets, nge_tcg_rewards, nge_tcg_mounts2 | ~47 vehicles (speeders, skiffs, podracers, walkers, jetpacks), X-34 passenger seat, 8 creature mounts, 15 droid + 3 creature pets, 26 TCG wearables |
| `solo_ships` | nge_ships, nge_ships_pob | N-1 + 16 fighters, 8 multi-crew ships, V-wing |
| `solo_structures` | nge_structures, nge_deeds | barn, diner, merchant tent, faction city decor, elite harvesters, geothermal generator, camps, mines (houses were already complete) |
| `solo_creatures_npcs` | nge_creatures2, nge_kashyyyk_npcs, nge_mustafar_npcs | 16 Kashyyyk/Mustafar creatures + Sher Kar, Wookiee/Trandoshan/Mustafarian NPC groups |
| `solo_planets` | kashyyyk, mustafar, zeltros, hoth, chandrila, hutta, space_kashyyyk, planet registries | 7 planets/zones + 6 Kashyyyk instance zones |
| `solo_hd_ui` (client only) | hd_ui | 2x UI |

## Installed 2026-12-15 (were pending), and what is still pending

**Live since 2026-12-15 11:20** (owner: "yes, install them"): every row below **except nge_stage**, which stays
`pending` (needs its C++ in a core3 build; its vendor category and guide page are switched off). nge_hairstyles went
live separately at 12:47. `solo_commands` (companion
command table, not goal 7) also stays pending. Installed with `swg tre cutover swap` (4 layers swapped, configs
untouched) + install-mod + Lua sync; the 11 scenarios pass on live. `DevKit/mods/goal7_install/PLAN.md`.

| Mod | What | Sandbox test |
|---|---|---|
| nge_hairstyles | 218 NGE hairstyles (Image Designer, skill capped at 12, and character creation); `solo_items_gear`, live 2026-12-15 12:47 | 25/25 + creation 14/14 bodies; all 218 checked offline |
| nge_collections1 | 102 GCW statuettes, Force relics, syndicate treasure (rare drops) | 114/114 |
| nge_collections2 | 148 rare-weapon trophies (humanoid NPCs 30+) | 151/151 |
| nge_collections3 | 34 Aurebesh tiles, 2 hanging lamps (decor vendor) | 36/36 |
| nge_collections4 | posed IG-88/stormtrooper statues, 5 Beast Master figures (pilot) | 7/7 |
| nge_collections5 | 236 more collection pieces as rare drops; 948 creatures that dropped nothing now can | 283/283 |
| nge_tusken_relics | 11 Tusken relics + Tusken King's rifle | 18/18 |
| nge_stage | stage controller, fog/smoke/pyro, backdrop generator (C++) | 24/24 |
| nge_event_decor | 134 pieces, 5 new decor vendor categories: 51 veteran rewards (holograms, toys, carbonite figures, statues, paintings), 25 Empire/Remembrance Day, 42 Life Day/Love Day, 12 Halloween, 4 event perks | 134/134 (twice) |
| nge_storyteller_props | 84 NGE storyteller props, 5 decor vendor categories: Hoth base gear, powered-down droids and tech, statues/fountains, Exar Kun tomb and wilds, town pillars/lamps/palettes (117 left out with reasons in `tools/select.py`) | 84/84 |
| nge_creatures3 (`solo_creatures_npcs`) | 15 NGE creatures with new models as wildlife: wampa + cracktooth narglatch (Hoth), 7 swamp creatures + angler king/queen and mutant acklay bosses (Nal Hutta), murra, hawk bat, spiketail blurrg (Chandrila) | 16/16 + wild look-around |
| nge_npc_loot (`solo_items_gear`) | 200 NGE NPC loot items: 176 junk in 5 themed groups (personal, tech, medical, contraband, military) dropped by stock NPCs via extra-roll rules, 24 heroic-dungeon decor pieces (Tusken, Axkva Min, Exar Kun, Star Destroyer) as rare keepable drops. Needs the extra-roll system (pending with the collections batches) | 209/209 |
| nge_planet_npcs (server Lua only, no layer) | Hoth's first NPCs: snowtrooper patrols and Rebel Hoth troopers in the live NGE snowtrooper / Rebel Hoth armor (server outfits), Imperial officers, probe droids; Black Sun gangs in Chandrila's wilds | 10/10 |

Pending stack check with all of the above (`swg tre layers check --pending --out mods/solo_stack_pending`, 2026-12-15):
0 removed, 0 changed, 0 unexpected, 3,274 paths added, all inside `solo_decor_collections`, `solo_creatures_npcs`, `solo_items_gear` + index row-supersets.
So installing every pending batch is one layer swap, still 9 layers.

## Don't have yet (by layer)

| Layer | Missing | Plan |
|---|---|---|
| decor_collections | 91 more Beast Master figures (complete assets) | after owner looks at the 5-figure pilot |
| decor_collections | ~100 collection pieces left after batch 5 (NGE meta tokens, fishing, statue parts, no-name pieces) | most not worth adding; see nge_collections5 README |
| decor_collections | functional veteran rewards (respec, ITT, storage increase, resource crate, Empire Day greeters, vet pet deeds) and holiday NPCs/vendors | need systems or the world-events runner, not just art |
| decor_collections | 117 storyteller props: renamed stock/Event Promoter models, nge_event_decor duplicates, building-sized walls/ships/harvesters | not adding (reasons per prop in `nge_storyteller_props/tools/select.py`) |
| decor_collections | 6 NGE event pieces that are only renamed stock items (gaming kiosk, fruit stand, meat rack, gravestone, monkey cage, defaced sign) | not adding: same model as furniture we have |
| decor_collections | 160 space collection pieces | needs JTL kill drops (Codex's lane) |
| items_gear | 57 factional armor schematics (Imperial assault/scout/stormtrooper, Rebel assault/battle/marine) | not adding: the armor is already on the vendor (nge_armor) or stock loot; NGE's schematics are appearance-armor drafts pre-CU has no system for; 47 more NPC loot templates left out as duplicates or look-alikes of working items (`nge_npc_loot/tools/plan.py`) |
| items_gear | 47 cybernetic limbs | needs client slot work (no cybernetics in pre-CU) |
| items_gear | 1,780 NGE crafting schematics | skip: NGE stats don't fit pre-CU crafting |
| vehicles_mounts | single-pod airspeeder, light-bending podracer, STAP | NGE-only effects / missing skeleton |
| vehicles_mounts | engine trail effects | owner put on hold |
| ships | 317 NGE hulls + 191 components | JTL, Codex's lane |
| structures | 50 GCW base turrets, 3 faction minefields | need a GCW base / minefield system |
| creatures_npcs | ~1,770 `mobile/` templates: 52 bring new creature models (15 now in nge_creatures3; rest are Urnsor'is, zombies, statues, vehicles, turrets, forage worms); the others are NPC looks on stock bodies (quest givers, outbreak, smuggler fences, Selonians, Azure Cabal) | NPC looks need quests/roles; Zeltros still has no NGE wildlife (none exists) |
| planets | Kashyyyk/Mustafar dungeon dressing (~300 objects) | needs spawn + quest work, not just art |
| core (systems) | collections window, Beast Master, heroics, storyteller, GCW bases, Jedi/Sith shrine statue | design work, not content |

## Not checked in the real client yet

Most batches since 12-12 passed server-side tests only: pets, TCG items/greeters, multi-crew ships, mounts,
structures, house signs. The owner's in-game look is the remaining check for those.
