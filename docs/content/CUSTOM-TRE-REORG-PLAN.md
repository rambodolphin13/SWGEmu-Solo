# Custom TRE reorganization plan

Claude, 2026-12-13 (T3 assignment, owner approved 14:58). Changing `config.lua` `TreFiles` or the client cfgs needs
the owner's OK.

> **Status 2026-12-13 16:00 (Claude; owner approved #2 at 15:28): step A is done, B–D not started. Nothing is
> installed.** `swg tre layers plan|build|check|lines` and `swg tre index` (DevKit `swgkit/trelayers.py`,
> manifest `DevKit/mods/LAYERS.toml`). Built into `DevKit/mods/solo_stack/`: `solo_index` 0.8 MB (53 row tables),
> `solo_core` 6 KB, `solo_decor_collections` 220.7 MB, `solo_items_gear` 120.3 MB, `solo_vehicles_mounts` 126.9 MB,
> `solo_ships` 89.8 MB, `solo_structures` 5.2 MB, `solo_creatures_npcs` 14.4 MB, `solo_planets` 326.6 MB, and the
> client-only `solo_hd_ui` 112.2 MB. All pass `swg tre verify --deep`.
> **Effective-content check** (`state/tre-layers/check.json`): on each side 41 custom TREs become 9. All 22,113
> custom paths compared: 22,112 byte-identical, 1 index row-superset (`string/en/player_structure.stf` gets back 1
> stock row its top copy had dropped), 0 removed, 0 changed, 0 added. Stock order identical. The `swg tre audit`
> findings on the new chain are the same as today (2 errors, 2 warnings, all already there and stock or Lua related).
> With `--pending` (into `mods/solo_stack_pending/`): +688 new paths, 10 index supersets, 0 changed, 0 removed.
> Differences from the design below: the 4 `planets_registry*` TREs put their row tables in the index, and their
> leftovers (`ui/ui_planet_map.inc`, `ui_ticketpurchase.inc`, galaxy map art) go to `solo_planets`. A lower copy of
> a datatable with fewer columns (`travel.iff` gains one fare column per planet) must be contained in the winner
> row by row, or the build stops. Masked differences (a lower copy or stock disagrees and today's winner is kept)
> are listed in `state/tre-layers/index-report.json`. 6 non-table paths whose custom copies differ (4 AT-RT camo
> meshes, 2 planet-map `.inc`) keep today's winner. Next: §5 B sandbox rehearsal.

## 1. Why

Every custom mod today is its own TRE (39 mounted, 6 more waiting). A TRE's copy of a file wins *whole*, so the
highest mod must carry every lower mod's rows of the shared index files. That is why most `TreFiles` comments say
"top: its CRC table and strings include every mod below it", and why each new pack means re-running
`mods/merge_top.py` and re-stacking. Measured on 2026-12-13 over the 69 `DevKit/mods/*/files` trees:

| Shared file | Mods shipping their own copy |
|---|---|
| `misc/object_template_crc_string_table.iff` | 54 |
| `string/en/static_item_n.stf` / `_d.stf` | 22 / 22 |
| `string/en/monster_name.stf` | 18 |
| `datatables/mount/logical_saddle_name_map.iff`, `valid_scale_range.iff` | 15 / 15 |
| `string/en/item_n.stf`, `frn_n.stf`, `frn_d.stf` | 13 / 12 / 12 |
| `datatables/mount/rider_pose_map.iff`, `saddle_appearance_map.iff`, `pet_deed.stf` | 6 / 6 / 7 |
| planet tables (`travel.iff`, `clientpoi.iff`, `waypoint_planets.iff`, `planet_n.stf`, `loading/*.iff`) | 5 each |
| `appearance/lat/all_m.lat` | 4 |

4,231 paths ship in more than one mod. All but about 50 are textures, appearances, shaders, object templates,
sounds and terrain, where the copies may well be identical (the build checks). About 50 are index files, where the
copies always differ. A mistake in a top copy drops a
lower mod's rows. The client then shows a missing name or appearance, or can't mount the item.

## 2. Two rules that stay

1. **Stock SWG TREs stay untouched and keep their order.** From `default_patch.tre` down to `bottom.tre`
   (`patch_*`, `data_*`, `top_house_assets.tre`, `bottom_house_assets.tre`) and the client's `hotfix_*`. The
   `mtg_patch_*.tre` / `mtg_planets.tre` files that sit in `/home/swgemu/tre` are **not mounted** (not in
   `TreFiles`). They stay library only.
2. **What players see must not change.** For every path, the file that wins in the new chain must be byte-identical
   to the one that wins today. The only exception is the generated index (§3.1), whose rows must be a *superset*
   of today's winning rows. Player-owned objects (items, deeds, vehicles, pets, structures) are stored in the DB by
   server template path and CRC, never by TRE name. So if every path still resolves to the same bytes, the DB
   can't tell the difference. That is the "zero loss" guarantee, and §5 checks it mechanically.

## 3. Target layout (top first)

| # | New TRE | Built from (today's TREs) | ≈ size |
|---|---|---|---|
| 0 | `solo_index.tre` (**generated**) | merged index files only (§3.1) | 3 MB |
| 1 | `solo_core.tre` | `solo_economy`, (pending) `solo_commands` | 1 MB |
| 2 | `solo_decor_collections.tre` | `nge_decor`, `nge_tcg`, `nge_tcg_decor2`, `nge_tcg_decor3`, `nge_som_decor`, `nge_house_signs`, `nge_tcg_capacity`, `nge_tcg_npcs`; pending `nge_stage`, `nge_tusken_relics`, `nge_collections1`–`4` | 225 + 13 MB |
| 3 | `solo_items_gear.tre` | `nge_armor`, `nge_weapons`, `nge_wearables`, `nge_tcg_items`, `nge_creature_loot`, `nge_tusken_loot` | 121 MB |
| 4 | `solo_vehicles_mounts.tre` | `barc_speeder`, `nge_speeders`, `nge_vehicles`, `nge_vehicles3`, `nge_mounts`, `nge_tcg_mounts2`, `nge_tcg_rewards`, `nge_pets` | 128 MB |
| 5 | `solo_ships.tre` | `nge_ships`, `nge_ships_pob` | 90 MB |
| 6 | `solo_structures.tre` | `nge_structures`, `nge_deeds` | 7 MB |
| 7 | `solo_creatures_npcs.tre` | `nge_creatures2`, `nge_kashyyyk_npcs`, `nge_mustafar_npcs` | 16 MB |
| 8 | `solo_planets.tre` | `zeltros`, `kashyyyk`, `mustafar`, `hoth`, `chandrila`, `hutta`, `space_kashyyyk` (the 4 `planets_registry*` TREs disappear into the index) | 321 MB |
| client only | `solo_hd_ui.tre` | `hd_ui` (Ninja client `uiHighDensity`; never on the server) | 107 MB |

Result: 39 custom mounts on each side → 9 (+1 client-only), and the pending 6 add **no** new mount.

Notes:
- `nge_tcg_rewards` (wearables + TCG creature mounts) and `nge_pets` (droid and companion pets, `pet_deed.stf`) go to
  vehicles/mounts because their mount and pet-deed tables are the hard part. Their item rows still go to the index.
- One planet TRE means a 321 MB rebuild when a planet changes. Planets rarely change. If that hurts, split it into
  `solo_planet_<name>.tre`; the index removes any order rule between them.
- **Not part of the reorg, still parked:** `abi_lamps`, `borries_torch_pack_1_1`, `dark_interiors`,
  `deathtrooper_armor`, `rank_plates`, `newspecies`, `preview_ground_01/02` (built or imported, never mounted), the
  source-only folders `kashyyyk_creatures`, `kashyyyk_harvest`, `mustafar_creatures`, `mustafar_fx`,
  `mustafar_harvest` (already inside `kashyyyk.tre` / `mustafar.tre`), `living_world` (no TRE), and the other client
  HD packs `hd_buildings/creatures/items/terrain/vehicles/weapons/wearables` (3.4 GB, client-only, opt-in).

### 3.1 The generated top: `swg tre index`

A new kit command builds `solo_index.tre` from a manifest `DevKit/mods/LAYERS.toml` (layer → mods, in order) and
holds **only** files that more than one layer (or stock) ships and that are row tables:

- `misc/object_template_crc_string_table.iff`: union of all rows (assert same CRC → same path, as `merge_top.py`
  does today), plus stock's rows.
- every `string/en/**/*.stf` shipped by ≥ 2 layers, or by one layer *and* stock: union of entries. A key defined
  differently by two mods is a **build error**, never last-writer-wins.
- `datatables/mount/*.iff` (`logical_saddle_name_map`, `valid_scale_range`, `rider_pose_map`,
  `saddle_appearance_map`, any future one): union of rows keyed by the table's key column; conflicts are errors.
- `appearance/lat/all_m.lat`: union of entries.
- planet tables: `datatables/travel/travel.iff`, `clientpoi/clientpoi.iff`, `player/waypoint_planets.iff`,
  `loading/*.iff`, `string/en/planet_n.stf`, `clientpoi_n/_d.stf`.
- `datatables/space/ship_chassis.iff`, `datatables/command/*` (solo_commands): same row union.

Each layer is then built **without** those files (`swg tre layers build <layer>`), so content layers hold disjoint
paths. For a path two layers both ship (the textures etc.), the builder keeps today's winner's bytes in the
higher layer and drops it from the lower one. It reports any pair that differs. Layer order then no longer
matters for correctness, only for those reported duplicates.

The command also writes `state/tre-layers/manifest.json`: every path → layer → sha1, plus today's winner sha1.
That file is the evidence for §5.

### 3.2 Adding a new CU/NGE pack afterwards

`swg tre import-pack` / `harvest` → `swg tre finish <mod>` (unchanged) → add `<mod>` to its layer in `LAYERS.toml`
→ `swg tre layers build <layer>` + `swg tre index` → `swg tre audit`. No re-stacking, no `merge_top.py`, no new
`TreFiles` line, no new client `searchTree` entry. Install is then "copy 2 TREs (layer + index) to the server and the
3 client folders + server Lua", which also fixes the server/client order drift noted below.

### 3.3 Drift found while writing this

`swg tre mounts` shows the client and server chains are **not** identical today. The client has `space_kashyyyk.tre`
(p49) above `nge_structures.tre` (p48); the server lists them the other way. The client has `top_house_assets.tre` at
p26 above all stock; the server has it near the bottom. `space_kashyyyk` and `nge_structures` share no file (checked), so that swap is harmless today.
`top_house_assets` vs the custom mods was not checked here. The
reorg should write both chains from the same manifest so they cannot drift.

## 4. Mapping of every current custom TRE

| Today (`TreFiles`, top first) | → New layer |
|---|---|
| `nge_house_signs`, `nge_som_decor` | decor_collections |
| `nge_tusken_loot` | items_gear |
| `nge_kashyyyk_npcs`, `nge_mustafar_npcs`, `nge_creatures2` | creatures_npcs |
| `nge_creature_loot` | items_gear |
| `nge_tcg_capacity`, `nge_tcg_decor3` | decor_collections |
| `nge_tcg_mounts2` | vehicles_mounts |
| `nge_tcg_items` | items_gear |
| `nge_tcg_npcs`, `nge_tcg_decor2` | decor_collections |
| `nge_deeds` | structures |
| `nge_ships_pob` | ships |
| `nge_tcg_rewards`, `nge_pets`, `nge_mounts` | vehicles_mounts |
| `nge_structures` | structures |
| `space_kashyyyk` | planets |
| `nge_vehicles3` | vehicles_mounts |
| `planets_registry_hutta`, `planets_registry_chandrila`, `planets_registry_hoth`, `planets_registry` | index (row tables) + planets (the `.inc` files and map art) |
| `hutta`, `chandrila`, `hoth`, `mustafar`, `kashyyyk`, `zeltros` | planets |
| `nge_tcg` | decor_collections |
| `nge_ships` | ships |
| `nge_wearables`, `nge_armor`, `nge_weapons` | items_gear |
| `nge_decor` | decor_collections |
| `nge_vehicles`, `nge_speeders`, `barc_speeder` | vehicles_mounts |
| `solo_economy` | core |
| **pending:** `nge_stage`, `nge_tusken_relics`, `nge_collections1`, `nge_collections2`, `nge_collections3`, `nge_collections4` | decor_collections (their Lua, loot and C++ installs are unchanged; see each README) |
| **pending:** `solo_commands` | core |

Server Lua (`custom_scripts/...`) is not in TREs and does not move.

## 5. Migration checklist (owner OK at the marked steps)

**A. Build (no OK needed, DevKit only)**
1. Write `swg tre index` + `swg tre layers build` (+ unit tests on the row-union and conflict rules) and
   `LAYERS.toml` with the table in §3.
2. Build all layers + index into `DevKit/mods/_layers/`. Do not touch the TRE folders.
3. **Effective-content check:** resolve every path in the old chain and the new chain (client order and server order
   separately) and compare winners. Pass = 0 paths removed, 0 non-index paths changed, and every index file a row-superset
   of today's winner (each old row present with identical value). Save the report next to the manifest.
4. `swg tre verify` on each new TRE; `swg tre audit` with a scratch config that mounts the new chain.

**B. Sandbox rehearsal (no OK needed for sandboxes)**
5. `swg backup create` + `verify`; restore into a fresh sandbox; point that sandbox's `TrePath`/`TreFiles` at the new
   chain (sandbox-local config only).
6. Before switching, run `swg backup probe` for the testers who own NGE items, deeds, vehicles and pets. Probe again
   after a restart on the new chain, then `swg backup compare`. Pass = same object IDs, templates and container paths.
7. Server log after start: 0 `unknown template`/`could not load` lines beyond today's baseline; same total object
   count as the pre-switch boot.
8. Scenarios: `items/nge_*`, `houses/*` (with `in:{house}`), `vehicles/*`, `pets/nge-pets/*`, `jtl/nge-*`,
   `guide/pages`, plus one real-client look at a vehicle, a mount, a TCG decor piece and the Guide (client-side
   strings/appearances can't be proven by the test client).

**C. Live switch (owner OK in chat)**
9. Backup. Stop server. Copy the new TREs to `/home/swgemu/tre` and the 3 client folders **next to** the old ones (old
   files are not deleted).
10. Replace the custom part of `TreFiles` and both clients' `swgemu_live.cfg` `searchTree` custom entries with the 9
    new ones, generated from `LAYERS.toml`. Stock lines are byte-identical before/after (diff checked).
11. Start; repeat steps 6–8 on live (probe compare against the pre-switch probe).

**D. Rollback (any time, ≤ 5 min)**
- Restore the saved `config.lua` and both `swgemu_live.cfg` (copies kept at
  `/opt/swgemu-solo/backups/devkit/<stamp>/` and `DevKit/state/tre-layers/rollback/`), restart. The old TREs are still
  on disk, and no DB write depends on the chain, so nothing else needs undoing.
- Old per-mod TREs are only removed after 7 days on the new chain and the owner's OK.

## 6. Open points for the owner

1. One `solo_planets.tre` or one TRE per planet (§3 note)?
2. Ship `solo_hd_ui` to the Ninja client by default, or keep the HD packs opt-in?
3. Should the parked imports (§3 notes) get a layer now, or stay out until each is tested?
