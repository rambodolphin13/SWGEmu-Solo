# CU/NGE gap pass, grouped by the new TRE layers

Claude, 2026-12-13 (T3 assignment #2b, owner approved 15:28). **Static scan only.** Nothing was installed or tested in
game for this pass. Builds on [MISSING-CONTENT.md](../cu-nge/MISSING-CONTENT.md): the 12-07 scan and the 12-12 re-scan.
Layers are from [CUSTOM-TRE-REORG-PLAN.md](CUSTOM-TRE-REORG-PLAN.md) and `DevKit/mods/LAYERS.toml`.

## Method

- Start from the 12-12 re-scan ([nge-object-gap-1212.csv](../cu-nge/nge-object-gap-1212.csv)): 29,069 NGE object
  templates (final NGE client index, Dec 2011), 11,370 not in our client on 12-12.
- Each of those 11,370 was checked again today:
  1. **Live since 12-12:** now resolves in today's client chain (`swg tre where`).
  2. **Built, pending:** in one of the built, not-installed TREs (`nge_stage`, `nge_tusken_relics`,
     `nge_collections1`–`4`, `solo_commands`).
  3. **Missing:** neither. For those, I also checked whether the library (MTG + SWG Source) has the template, and
     carried over the 12-12 asset trace ("complete" = every mesh, skeleton, shader and texture found).
- Per template: [nge-object-gap-1213.csv](../cu-nge/nge-object-gap-1213.csv) (new columns `status_1213`,
  `in_library`, `library_src`). Script: `scan/gap_1213.py`.

## Totals

| | Templates |
|---|---:|
| Missing on 12-12 | 11,370 |
| Live since 12-12 (`nge_creature_loot`, `nge_som_decor`, `nge_house_signs`, Kashyyyk/Mustafar NPCs, …) | 232 |
| Built and pending (not installed) | 269 |
| **Still missing** | **10,869** |
| … of those, client assets traced complete | 886 |
| … of those, template in the library | 10,869 (all) |

Most of the 10,869 are never meant as items: NPCs (2,536), quest props and storyteller pieces, schematics (1,780),
static world-building and dungeon objects, ship hulls and parts (JTL, Codex's lane). The groups below are the ones
worth adding.

## Built and pending (269): one layer, no new mount

All six go into `solo_decor_collections`. `swg tre layers build --pending` (into `DevKit/mods/solo_stack_pending/`)
adds them as **688 new paths and 10 index row-supersets, with 0 existing paths changed or removed**. So installing
them later is a layer + index swap, not 6 new TREs.

| Pack | Templates | What | Sandbox evidence |
|---|---:|---|---|
| `nge_collections2` | 107 | rare-weapon trophies from humanoid NPCs lvl 30+ | 151/151 |
| `nge_collections1` | 102 | GCW statuettes, Force relics, syndicate treasure (rare drops) | 114/114 |
| `nge_collections3` | 36 | Aurebesh tiles, 2 hanging lamps (decor vendor) | 36/36 |
| `nge_tusken_relics` | 12 | 11 Tusken relics + Tusken King's rifle trophy | 18/18 |
| `nge_collections4` | 7 | posed IG-88 / stormtrooper statues, 5 Beast Master figures (pilot) | 7/7 (308 checks for all four) |
| `nge_stage` | 5 | stage controller, fog/smoke/pyro machines, backdrop generator (C++) | 24/24 |
| `solo_commands` (core) | — | command table rows only (index) | — |

## Still missing, by layer (top candidates first)

### `solo_decor_collections` (biggest gap)

| Group | Missing | Assets complete | Notes |
|---|---:|---:|---|
| `loot/creature_loot/collections` (non-space) | 385 | all | NGE collection pieces still left after batches 1–4: bondar shards, fried ice cream / fryer parts (49), backdrop parts, bone and glass-shelf sets. Plain rare drops or decor, like batches 1–3. |
| `loot/creature_loot/collections/space` | 160 | all | Space collection pieces. Drop source would be JTL kills (Codex's lane). |
| `item/beast` (converted pet decorations) | 143 | 96 | Beast Master "still creature" decor. Pilot of 5 is in `nge_collections4`. The rest is waiting for the owner's look at the pilot. |
| `tangible/item` misc decor | 56 | 56 | small decor leftovers from the 12-12 review |
| `veteran_reward` | 80 | not traced | NGE veteran rewards: candidates for the veteran/decor vendor |
| `holiday/empire_day`, `love_day`, … | ~100 | not traced | event decor; would fit the world-events runner (`swg event`) as rewards |
| `collection/reward`, `collection` | 490 | not traced | collection *rewards* and collection counters. The pre-CU client has no collection window, so only the reward objects are usable. |

**Update 12-13 evening (Claude):** the 385 above counts the 49 fried-ice-cream fruits twice; the real number is 336.
`nge_collections5` (DevKit `mods/nge_collections5/README.md`) builds 236 of them as rare drops (pending, sandbox 283/283).

**Next (suggested):** install the 6 pending packs via the layer swap; then a `nge_collections5` with the 385 remaining
non-space pieces (same rare-drop pattern as batches 1–3), then the rest of the Beast Master figures after the owner
looks at the 5-figure pilot.

### `solo_items_gear`

| Group | Missing | Assets complete | Notes |
|---|---:|---:|---|
| `wearables/cybernetic` | 47 | 47 | limbs; needs client slot work (Codex's cybernetics review, `ClientBuild/`), not just a TRE |
| armor | 13 | — | base/test templates only. Armor is done. |
| weapons | 25 | — | NPC droid/turret/creature weapons and 5 grenades on a dev mesh. Weapons are done for players. |
| `loot/npc_loot`, `loot/generic_usable`, `loot/factional_schematic` | 304 | not traced | NPC junk loot, usable loot, factional schematics: next items pass |
| `hair/*` (rodian, zabrak, human, …) | 160+ | not traced | NGE hairstyles; needs customization data, client-side checks |
| schematics (`draft_schematic/armor`, `weapon`, `clothing`, …) | 1,780 | — | NGE crafting schematics. NGE stats don't fit pre-CU crafting. Low value; skip unless a crafting design asks. |

### `solo_vehicles_mounts`

| Group | Missing | Notes |
|---|---:|---|
| vehicles + deeds | 26 | almost all exist under our own names (Flare-S, hoverlifter, STAP, RIC-920, XP-38, AT-RT/AT-XT). Really missing: single-pod airspeeder, light-bending podracer. |
| pet/droid deeds | 1 | tutorial droid |
| TCG mounts | 3 | armored tauntaun, armored varactyl, riding tauntaun (NGE has creature models only) |
| `intangible/beast`, `intangible/pet/beast_master` | 206 | Beast Master pet control devices: profession system, not content |

Vehicles and mounts are essentially complete. Passenger seats are a C++ design item (goal 7), not a TRE gap.

### `solo_ships`

`ship` 381 (317 hulls + 62 asteroids) and `ship_component` 191 missing. JTL is Codex's lane: not traced here.

### `solo_structures`

| Group | Missing | Notes |
|---|---:|---|
| houses + house deeds | 55 | none really missing: alternate NGE paths for buildings we sell under our names (12-12 check) |
| other deeds | 3 | 3 faction minefields (need a minefield system) |
| `installation/turret/gcw` | 50 | GCW base turrets: tied to a GCW base system |
| TCG structure deed wrappers | 12 | deeds for houses we already sell |

### `solo_creatures_npcs`

`mobile` 1,787, `mobile/ep3` 307 (Kashyyyk, mostly done as `nge_kashyyyk_npcs`), `mobile/beast_master` 180,
`mobile/som` 114 (Mustafar, mostly done as `nge_mustafar_npcs`), `mobile/npe` 51, `hologram` 35. All templates are in the
library. Assets weren't traced (creature appearances pull many animations, and the 12-12 traces show missing
`*_idl_stand_look.ans` for some species). **Next (suggested):** trace `mobile/` against SWG Source, then pick
creatures that fill empty spawn zones on our new planets (Hoth, Chandrila, Hutta, Zeltros).

### `solo_planets`

No planet in this scan is missing: Kashyyyk, Mustafar, Hoth, Chandrila, Hutta, Zeltros and space Kashyyyk are live.
World-building that belongs to the planets layer and is still missing: `building/kashyyyk` 116, `dungeon/mustafar` 43,
`static/structure/dathomir` 35, `static/worldbuilding/*` ≈ 100. Most are dungeon and POI dressing for NGE
instances (Kashyyyk/Mustafar dungeons) that need spawn and quest work, not just a TRE.

### `solo_core`

No item gap. CU/NGE *systems* (collections window, Beast Master, heroics, storyteller, GCW bases) are design work. They
are listed in Codex's `research/CU-NGE-GAP-LIST.md`, not here.

## What to add next (suggested, owner picks)

1. **Install the 6 pending packs** through the layer swap (`swg tre layers build --pending` is already proven
   additive: 0 changed, 0 removed). Needs the owner's OK and the sandbox rehearsal (plan §5 B).
2. **`nge_collections5`**: the 385 remaining non-space collection pieces as rare drops/decor (decor_collections).
3. **Beast Master figures**: the 96 with complete assets after the pilot look (decor_collections).
4. **Veteran rewards + holiday decor** (~180, trace first) for the decor vendor and world events.
5. **Creatures for the new planets**: trace `mobile/`, then a `nge_creatures3` (creatures_npcs).
6. Later: hairstyles (client customization checks), cybernetics (client slots; Codex is reviewing), space
   collections (JTL drops).
