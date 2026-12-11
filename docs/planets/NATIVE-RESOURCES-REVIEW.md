# Native resources change: independent review

Reviewed 2026-12-11 by Claude (sandbox only, nothing live). This review covers `DevKit/mods/resource_natives.py`, which adds
`*_zeltros`, `*_kashyyyk_main` and `*_mustafar` rows to `datatables/resource/resource_tree.iff`. The tool's output is in
`DevKit/state/resource-natives*/`. All conclusions come from code, data and sandbox runs, not from the tool's own docs.

## Verdict

**Safe to approve.** The change only adds rows. Existing resources keep their type, class chain, attributes and zone,
because the server stores every spawn by name and class strings, never by tree position. Nothing on the server or the
client looks up a resource by row index.

The change is also less irreversible than feared. If the TRE is removed later, the native spawns already in the
database still load and still work on the server. The one cost of removing it: clients without the new rows show those
resources with a generic name and icon.

Conditions:

1. Ship the **same** `resource_tree.iff` to the server TreFiles **and** the client. If the server has it and the client
   does not, native resources still work, but the client shows a fallback icon and no parent class name.
2. Use the `resource-natives` output that matches the zones you enable. The `-hoth` and `-chandrila` variants are
   supersets with the same first 135 rows.
3. Take the usual backup before the deploy. If you roll back the TRE, native spawns stay in the database and keep working.

## What was checked

### 1. The table diff (all three outputs against the stock client tree)

| Output | Rows before -> after | New rows | New INDEX range |
|---|---|---|---|
| `resource-natives` | 725 -> 860 | 135 | 1200-1334 |
| `resource-natives-hoth` | 725 -> 905 | 180 | 1200-1379 |
| `resource-natives-chandrila` | 725 -> 950 | 225 | 1200-1424 |

For all three outputs:

- **Columns:** the same columns and column types as stock.
- **Stock rows:** keep their order; no cell and no INDEX changed.
- **Names:** no duplicate names.
- **New rows:**
  - Each new row's class chain matches its `_naboo` sibling except the leaf (0 mismatches).
  - No new row matches two zones, so `setZoneRestriction` is unambiguous.
  - None falls under a random, minimum or fixed pool include class. They are reached only by the native pool.
- **Stock tree copies:** the server's tree is byte-identical to the client's (md5 `e8b05cbb...`).
- **Stock quirks:** the stock tree already has a duplicate INDEX (671 is both `fiberplast` and
  `energy_renewable_unlimited_solar_yavin4`), and the game works with it. That is further evidence that nothing relies
  on the index.

### 2. How the server stores spawns

- `ResourceSpawn.idl` persists these fields:
  - `spawnType` (for example `meat_wild_talus`)
  - `spawnName`
  - the class chain as two string vectors (`spawnClasses`, `stfSpawnClasses`)
  - attributes
  - `zoneRestriction`, `surveyToolType`, `containerCRC`
  - the spawn maps
- There is no tree index or tree pointer.
- Checked in a real database: I dumped `resourcespawns.db` from the restored sandbox (`db5.3_dump` on a copy) and
  decompressed records. They contain only those strings, for example `meat_wild_talus`, `Organic` ... `Talusian Wild
  Meat`, `organic` ... `meat_wild_talus`, and the attribute names.
- `ResourceTree::buildTreeFromClient` never reads column 0 (INDEX). It builds parents from the CLASS columns in row
  order, so appended rows cannot re-parent earlier rows.

### 3. Other server code that touches the tree or classes

Every path below uses names. None uses positions.

| Use | How it matches |
|---|---|
| Crafting slots (`ResourceSlot::add`) | `spawn->isType(contentType)`: a string compare against the **stored** class vectors |
| `/resource find`, `ResourceMap::getTypeSubset` | Stored stf class strings |
| Creature harvesting, forage, droid harvest (`getCurrentSpawn`) | `spawn->getType().indexOf(restype)` on the stored type name |
| Survey, sample, missions, interplanetary survey (`getResourceListByType`) | Stored `surveyToolType` |
| Loot resource containers | `isType` |
| Pools (random, minimum, fixed, native) | `isType` and `getEntry(name)` |
| Recycler (`isRecycledResource`, `getRecycledVersion`) | Fixed stock names, unaffected |
| Startup (`loadResourceSpawns`) | `getEntry(type)` by name, only to add spawn maps for newly active zones. It is null-safe: an unknown type skips that step, and the spawn still loads. |

### 4. What the client does with the index

There is no SOE client source in the Reference Library. The reconstruction in `ClientBuild/swg-ninja-client` shows:

- `ResourceClassObject::loadTreeFromIff` skips rows with INDEX <= 0 and builds the tree from the CLASS columns. It
  puts the index into a map that it hands to `Universe::resourceClassTreeLoaded`.
- `ClientUniverse::resourceClassTreeLoaded` is **empty**.
- Every client lookup is by name through `Universe::getResourceClassByName`: ResourceTypeManager, the survey UI, draft
  schematic text and ResourceIconManager.
- When a class is unknown, the client warns and falls back:
  - "type with no parent": no parent label is shown.
  - The icon falls back to `inorganic`.
  - The client does not crash.
- The new indexes (1200+) do not collide with stock indexes (max 950).

## Sandbox tests

All test data is in `DevKit/state/natives-review/`. Each phase folder holds the server's own spawn dump
(`resource_manager_spawns.lua`) and the resource log lines.

### Sandbox `natives`, restored live backup

- Setup: slot 9, restored from `20261210-212504-before-nge-planets-sandbox`, with stock resource zones.
- Comparison: a hash over every spawn's name, type, class chain, attributes, zone, survey type and container.

| Phase | Tree | Map built | Pools spawned | Spawn hash vs A |
|---|---|---|---|---|
| A | stock | 15120 | 0 | `b82bd57b` (baseline) |
| B1 | natives TRE first in TreFiles | 15120 | 0 | identical: 0 missing, 0 new, 0 changed |
| B2 | natives, second restart | 15120 | 0 | identical |

This also covers the "TRE shipped but zone not enabled" case: nothing spawns and nothing changes.

### Sandbox `nge-planets` (same backup, zeltros/kashyyyk_main/mustafar enabled in activeZones)

| Phase | Tree | Map built | Native pool | Spawn hash |
|---|---|---|---|---|
| C0 | stock | 15120 | 126 warnings "Couldn't spawn ... kashyyyk_main" etc. | `b82bd57b`, same as A |
| C1 | natives | 15120 -> 15246 | **spawned 126**, 0 warnings | 0 missing, 0 changed, 126 new |
| C2 | natives, second restart | 15246 | spawned 0 | identical to C1 |
| D | natives TRE **removed** (rollback) | 15246 | spawned 0, 0 warnings | identical to C1 |

Sample class chains, the same in every phase:

| Spawn | Type | Chain |
|---|---|---|
| Amuro (existing) | `steel_kiirium` | inorganic > mineral > metal > metal_ferrous > steel > steel_kiirium |
| Asyumecryo (existing) | `bone_avian_naboo` | organic > creature_resources > creature_structural > bone > bone_avian > bone_avian_naboo |
| Hauti (new) | `bone_avian_zeltros` | the same chain with a zeltros leaf |
| Hasee (new) | `meat_herbivore_kashyyyk_main` | organic > creature_resources > creature_food > meat > meat_herbivore > meat_herbivore_kashyyyk_main |

### In-game probe (test client, nge-planets)

Run with the natives TRE in place (C2) and again after rollback (D). Both runs had 5 passed, 0 failed.

- `/resource info` resolves the existing spawn Amuro.
- `/resource create` gives inventory containers for existing Amuro (Steel), existing Asyumecryo (Avian bone) and the
  new native Hasee (Herbivore Meat).
- The crafting check: `/resource find <class>` uses the same stored-class compare as `ResourceSlot::add`. Each class
  below is a real schematic slot class:
  - `metal` (`knife_survival`) still finds existing Amuro.
  - `bone` (`armor_segment_bone`) still finds existing Asyumecryo.
  - `meat` (`dessert_pkneb`) finds new Hasee.
  - `bone_avian` finds new Hauti.
- `/resource list kashyyyk_main` lists the natives with proper names (for example "Kashyyykian Herbivore Meat").

Limit: the test client cannot send the crafting add-ingredient packet, so no full crafting session was run. The slot
check is the `isType` string compare quoted above, and it reads only the stored strings that phases A to D show are
unchanged.

## Notes

- With the zones enabled but without the natives tree (C0), the native pool logs 126 "Couldn't spawn" warnings on
  every start. That is the state the live server reaches if the zones go live before this TRE.
- The class display names copy a stock quirk: a double space in "Kashyyykian  Animal Bones". Stock has the same in
  "Nabooian  Animal Bones" and others.
- Sandboxes used: `natives` (slot 9, stopped) and `nge-planets` (slot 6). In `nge-planets` the review TRE line is
  commented out of `config-local.lua`, and its database now holds the 126 native spawns.
