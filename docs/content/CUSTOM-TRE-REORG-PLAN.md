# Custom TRE reorganization plan

Claude, 2026-12-13 (T3 assignment, owner approved 14:58). Changing `config.lua` `TreFiles` or the client cfgs needs
the owner's OK.

> **Status 2026-12-14 00:30 (Claude, T3 dispatch after Codex's GO-WITH-FIXES review): A and B done, the four review
> fixes done (SWG-030–033), C–E not run. Nothing is installed on live or in a played client.**
> - **Rollback is scripted and proved (SWG-030).** `swg tre cutover status|plan|apply|rollback` (DevKit
>   `swgkit/trecutover.py` + `cutoverkit.py`). On copies of all 5 targets (WSL sandbox server, the checkout mirror and
>   the 3 client folders): apply 39 s, rollback 9.6 s. Every file in each folder was hashed before apply and after
>   rollback: byte-identical (sandbox TRE folder 118 files, sandbox conf 10, project client 1,033, Program Files
>   1,122, test-client 1,064, mirror 126). A second apply or rollback does nothing. Client cfgs are byte-identical to
>   what Launcher 0.10.0 writes (288/288 cases against its compiled `TreConfig.cs`).
> - **The next build works after the switch (SWG-031).** `swg tre layers freeze` (also run by `cutover apply`) saves
>   the pre-switch chains. Once the configs mount the layers, plan/build/check/lines rebuild from that frozen view.
>   Proof on the real data with synthetic post-switch views: all 10 layers rebuilt byte-identical, check 0 unexpected
>   (base and `--pending`).
> - **Audit compared path by path, known stock differences pinned (SWG-032)**, §3.3.
> - **Coverage (SWG-033)**, §5 B rehearsal 2: owner holdings, structures, 12 JTL, x34, planets and the full pending
>   set with matched controls.
> - **New hazard (SWG-038):** a pending mod's object Lua without its TRE crashes core3 when such an object is
>   created. Step E installs the Lua after the TRE and removes it before a rollback.
>
> **Step A (2026-12-13 16:00; owner approved #2 at 15:28):** `swg tre layers plan|build|check|lines` and `swg tre index` (DevKit `swgkit/trelayers.py`,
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
> meshes, 2 planet-map `.inc`) keep today's winner.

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

**After the switch** the configs name the 9 layers, not the 41 per-mod archives. `swg tre layers plan|build|check|lines`
then read the old chains from `DevKit/state/tre-layers/source-views.json` (`--source auto`, the default). That file is
the pre-switch mount order with a sha256 for every custom archive. `swg tre layers freeze` writes it, and
`swg tre cutover apply` writes it too if the kit chains are not layered yet. If an archive named there has moved, the
byte-identical `DevKit/mods/<mod>/<file>` copy is used (all 41 are identical today). If the stock part of a chain
differs from the frozen one, or an archive is missing, the command stops. **Keep `source-views.json` and the old
per-mod TREs** (on the server or in `DevKit/mods`) for as long as layers get rebuilt this way.

### 3.3 Drift found while writing this

`swg tre mounts` shows the client and server chains are **not** identical today. The client has `space_kashyyyk.tre`
(p49) above `nge_structures.tre` (p48); the server lists them the other way. The client has `top_house_assets.tre` at
p26 above all stock; the server has it near the bottom. `space_kashyyyk` and `nge_structures` share no file (checked), so that swap is harmless today.
`top_house_assets` vs the custom mods was not checked here. The
reorg should write both chains from the same manifest so they cannot drift.

**Known stock differences, pinned (SWG-032).** `swg tre layers check` resolves these paths in the old and the new
chain of each side and reports `known stock differences kept as they are` (n/n). If one changes, the check counts it
as unexpected. The audit findings are also compared path by path (`only_old` / `only_new` in `check.json`), not only
their counts.

| Check | Side | Paths | Why |
|---|---|---|---|
| client-server-differ | both | `datatables/appearance/door_style.iff`, `string/en/craft_item_ingredients_d.stf`, `_n.stf` | the client mounts stock `top_house_assets.tre` at 26 above every patch, the server lists it near the bottom, so the client reads its copies and the server reads `patch_12_00.tre` |
| server-shared-missing | server | `object/tangible/loot/quest/shared_schematic_apron_s01_quest_02/03/04.iff` | stock Lua (`loot/quest/objects.lua`) names three apron schematics no TRE ships |
| client-same-priority | client | `texture/corellia_metal_detail_a.dds` | stock `bottom.tre` and `bottom_house_assets.tre` are both priority 0 and differ on it |
| server-loose-files | server | `terrain/mustafar_height.tga`, `terrain/test_terrain.trn` | loose files under the server `bin/` override every TRE |

Last check (2026-12-13): server 8/8 and client 4/4 unchanged, audit findings identical path by path, 0 unexpected.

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

A and B are done. C (base switch) and D (rollback) are scripted; E (pending layer) is a separate, optional step.

**A. Build (no OK needed, DevKit only)**
1. Write `swg tre index` + `swg tre layers build` (+ unit tests on the row-union and conflict rules) and
   `LAYERS.toml` with the table in §3.
2. Build all layers + index into `DevKit/mods/_layers/`. Do not touch the TRE folders.
3. **Effective-content check:** resolve every path in the old chain and the new chain (client order and server order
   separately) and compare winners. Pass = 0 paths removed, 0 non-index paths changed, and every index file a row-superset
   of today's winner (each old row present with identical value). Save the report next to the manifest.
4. `swg tre verify` on each new TRE; `swg tre audit` with a scratch config that mounts the new chain.

**B. Sandbox rehearsal (no OK needed for sandboxes): done**
5. `swg backup create` + `verify`; restore into a fresh sandbox; switch it with `swg tre cutover apply --targets FILE`
   (the real procedure, on copies) or the older sandbox-local override `swg backup sandbox tre`.
6. Before switching, run `swg backup probe` for the testers and `/snoop <name> export` the owner's characters. Probe
   again after a restart on the new chain, then `swg backup compare`. Pass = same object IDs, templates and
   containers.
7. Server log after start: 0 new `unknown template`/`could not load` lines (`logdiff`). The total object count
   includes dynamic spawns, so compare the first periodic save of each boot (about 330 s) for a step change only.
8. Scenarios: `items/nge_*`, `houses/*`, `vehicles/*`, `pets/nge-pets/*`, `jtl/nge-*`, `structures/nge-*`,
   `planets/*`, `guide/pages`, plus one real-client look (C11).

Results:
- **Rehearsal 1** (2026-12-13 16:00, sandbox `claude-tre`, `DevKit/state/tre-layers/rehearsal/REPORT.md`): 9 layers
  read, 0 new boot lines, probes equal (Testclaude 212 objects, Testbackup 16), 126/126 deployed scenarios pass.
- **Rehearsal 2** (2026-12-13/14, sandbox `claude-cutover` slot 4, backup `20261213-150003-auto`, live core3 binary,
  evidence `DevKit/state/tre-layers/cutover/demo/`). The tool switched a full copy of `/home/swgemu/tre` and the
  sandbox conf plus copies of the mirror and the 3 client folders (5 targets).
  - Apply 39.2 s (server 14.0, mirror 4.8, clients 5.2–5.7), again: "already applied" 8.8 s. Rollback 9.6 s, again:
    "nothing to roll back". Pending apply 26.7 s, rollback 8.0 s. After both cycles every file of every target is
    byte-identical to its pre-apply hash list.
  - Clients on the new chain: project and Program Files 149,014 paths, 0 removed/changed/added, 1 index superset;
    test-client 0 removed/changed, 742 added (the 7 mods it lacked), 11 supersets. Stock order identical, known
    differences 4/4.
  - Owner holdings: Wemi 20 objects and Carteo 41 objects (`/snoop export`) identical before, on the new chain and
    after rollback. Testers: 212 + 16 objects equal; after rollback, only what the scenarios added in between
    (12 JTL ships with devices, granted credits).
  - Boot logs: 1 new line on the new chain and 2 after rollback, all random bazaar samples or a client netstatus line.
    First periodic save: old 165,527 / 165,406 / 165,516, new 165,683, pending 165,708 (no step change).
  - Gap scenarios on the new chain: `structures/nge-*` 6/7 (generator and 5 elite harvesters pass;
    `nge-camp-basic` fails identically on the old chain), 12/12 non-POB `jtl/nge-*` 4/4 each, `vehicles/x34-passenger`
    23/23. `planets/all` 187 pass/5 fail on the new chain and 167/44 on the old chain (shuttle and move timing on
    this sandbox). Its Nayli and Bilbousa shuttle misses pass alone: `chandrila-arrive` 15/15 and `hutta-arrive`
    10/10 on both chains.
  - Pending chain with the full pending server Lua: `nge_collections1` 114/114, `2` 151/151, `3` 36/36, `4` 7/7,
    `5` 283/283, `nge_tusken_relics` 18/18, `guide/pages-nge` 6/6, decor packs (som, tcg_decor2/3, tcg_items,
    tcg_npcs) all pass. `houses/nge-stage` 6/23 (needs its C++). Controls on the old chain: collections1 0/228,
    collections3 0/72, collections4 0/14, collections5 0/102 (stopped early), tusken relics 0/36, nge-stage 1/6. The
    seven failures excluded in rehearsal 1 were all a missing install, not the chain. `underscore-planet-ticket`
    needs the zeltros sandbox's throwaway planet and was not run.
  - **Hazard found:** on the old chain with the pending object Lua installed but without the pending TRE, core3
    segfaulted on the first such object it created (`TkWk11 segfault at 0`). See E.

**C. Live switch (owner OK in chat): base stack only, no pending packs, no rebuild**

One command switches 5 targets. Its default target set is the live one: `server` (WSL `/opt/swgemu-solo/source/MMOCoreORB/bin/conf`
+ the `TrePath` it names, `/home/swgemu/tre`), `server-mirror` (the checkout `MMOCoreORB/bin/conf` + `SWGSPProject/tre`),
`client-project` (`StarWarsGalaxies`), `client-pf` (`C:\Program Files (x86)\StarWarsGalaxies`) and `client-test`
(`ClientBuild/test-client`). Per target it:
- snapshots every config file (all top-level `*.cfg` of a client; `config.lua` and `config-local.lua` of a server, or
  their absence) plus a `before.json` holding the size and sha256 of each config and archive involved;
- copies the layers that are missing, each through a `.partial` file whose hash is checked before it is renamed. It
  never overwrites a different file of the same name;
- writes the restore receipt (`solo-stack.restore.json`, the launcher's format) and a `.bak` of the config, then
  rewrites only the custom part of the mount list.
Clients get `searchTree_00_35..27` (test-client keeps its HD packs: max 43, HD 43–36, `solo_hd_ui` 39). The server
gets 9 `TreFiles` lines above `default_patch.tre`. Stock lines and every other byte stay the same. It refuses if a
client or that `bin/`'s core3 is running, if `config-local.lua` sets `TreFiles`, or if a custom archive it doesn't
know is mounted. Re-running it changes nothing. Launcher 0.10.0's "install solo stack" writes byte-identical client
cfgs and receipts. Use either the launcher or the tool for a client, not both. `cutover status` reads either receipt.

| # | Step | Accept when |
|---|---|---|
| C1 | `swg tre verify --deep` on `mods/solo_stack/*.tre`; `swg tre layers check` | verify clean; `unexpected differences: 0`; known 8/8 server, 4/4 client; audit same findings |
| C2 | `swg tre cutover plan --diff` (read-only) | 5 targets `ready`, copy 9 (test-client 10), conflict 0, launcher checksums `same`; the diffs touch only custom lines |
| C3 | `swg backup create` + `swg backup verify`; probes of the testers and the owner's characters (`swg backup probe live`, `/snoop <name> export`); keep the core3 boot log | backup verified; probes saved |
| C4 | Close every client; `swg server stop` | no `SwgClient`/`swgemu` process; core3 down |
| C5 | `SWG_ACTOR=<you> swg tre cutover apply --live` (about 1 min; 39 s on copies) | `ok`; every target `applied`; `state/tre-layers/source-views.json` written; record in `state/tre-layers/cutover/<stamp>-apply.json` |
| C6 | `swg tre cutover status` | all 5 `applied`, same stack |
| C7 | Commit the changed checkout `MMOCoreORB/bin/conf/config.lua` (Solo repo) with the owner's OK | the next deploy does not revert the switch |
| C8 | `swg server start`; logdiff of the boot log against C3's | 0 new `unknown template` / `could not load` lines |
| C9 | Probe again and `swg backup compare`; `/snoop` the owner's characters and compare | same object IDs, templates and containers |
| C10 | Scenario set of §5 B 8 on live (or on a fresh restore of the post-switch backup) | same results as the sandbox run |
| C11 | Owner looks in the real client: a vehicle, a mount, a TCG decor piece, the Guide, a JTL ship, the HD UI | looks as before |
| C12 | `swg tre layers check` again (now from the frozen view) | 0 unexpected |

**D. Rollback (any time; 9.6 s on copies, plus a server restart)**

1. Close every client, `swg server stop`.
2. `SWG_ACTOR=<you> swg tre cutover rollback --live`. Per target, in reverse order, it restores each config from the
   snapshot, deletes only the layers the apply added (files that were there before stay), checks every config and
   archive against `before.json` and reports `byte-exact: True`. It moves the receipt and the `.bak` into the snapshot.
   Running it again reports `nothing to roll back`.
3. If the checkout `config.lua` was committed in C7, commit the restored one.
4. `swg server start`; probe and compare as in C9.

Snapshots: `DevKit/state/tre-layers/rollback/<stamp>/<target>/` (Windows targets) and
`/opt/swgemu-solo/backups/devkit/tre-cutover-<stamp>/server/` (copied back to the Windows folder too). By hand,
without the tool: copy the snapshot's config files back and delete the `solo_*.tre` files listed under `Added` in
the receipt. No DB write depends on the chain. The old per-mod TREs are never touched; remove them only after 7
days on the new chain and the owner's OK. Keep `source-views.json` and the `DevKit/mods` copies (§3.2).

**E. Optional second step: the pending layer (separate owner OK, after C is accepted)**

`mods/solo_stack_pending/` adds `nge_collections5` and the 6 pending NGE packs (`nge_stage`, `nge_tusken_relics`,
`nge_collections1`–`4`) plus `solo_commands`. Only `solo_index.tre` and `solo_decor_collections.tre` differ from the
base stack. No new mount. `swg tre layers check --pending`: 0 changed, 0 removed, 1,213 added paths, 12 index
supersets. The only audit difference is the CRC template count, 18,911 → 19,416. The owner accepted on 2026-12-13
that 948 creature templates with no loot get collection drops (`nge_collections5`).

| # | Step | Accept when |
|---|---|---|
| E1 | C1–C4 with `--pending` (`layers check --pending`, `cutover plan --pending`) | as C1–C4; launcher checksums `differ` (it bundles the base stack); plan shows `other-stack` (base applied) |
| E2 | `swg tre cutover rollback --live`, then `swg tre cutover apply --live --pending` (apply refuses to swap a stack in place) | both `ok`; status `applied` |
| E3 | Server Lua, **after** E2 and with the server stopped: `swg tre install-mod <mod> --yes` for each of the 7 (object templates + include line in `custom_scripts/object/serverobjects.lua`), plus each pack's loot, `solo_extra_rolls` and mobile Lua (README), then `swg server sync scripts` | object Lua never live without the pending TRE (core3 segfaults on creating such an object, SWG-038) |
| E4 | `nge_stage` needs its C++ (`SoloStageControllerMenuComponent`, ComponentManager) in a core3 build. Without it, leave its deed out of loot and vendors | build passes, `houses/nge-stage` passes |
| E5 | Scenarios `items/nge_collections1`–`5`, `items/nge_tusken_relics`, `guide/pages-nge`, `houses/nge-stage` plus the C10 set | as §5 B rehearsal 2 (all pass; nge-stage only with its C++) |
| E6 | Rollback: stop the server, **remove the pending Lua first** (include lines and files from E3), then `cutover rollback --live`, `cutover apply --live` (base) | byte-exact, as D; no pending object Lua left |

## 6. Open points for the owner

1. One `solo_planets.tre` or one TRE per planet (§3 note)?
2. Ship `solo_hd_ui` to the Ninja client by default, or keep the HD packs opt-in?
3. Should the parked imports (§3 notes) get a layer now, or stay out until each is tested?
