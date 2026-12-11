# Deploying the new planets (Zeltros, Kashyyyk, Mustafar)

Written 2026-12-10 for the morning deploy. One pass, in this order, with the owner's OK for every step that
touches live. Planet docs: [ZELTROS.md](ZELTROS.md), [KASHYYYK.md](KASHYYYK.md), [MUSTAFAR.md](MUSTAFAR.md);
recipe: [ADDING-A-PLANET.md](ADDING-A-PLANET.md) (its "Current stack" section is the source for the TRE order).

Rehearsed 2026-12-10 23:00 in sandbox `planets-rehearsal` (backup `20261210-212504-before-nge-planets-sandbox`,
slot 8), with core3 built from live source plus the planet C++ only (`/opt/swgemu-build/planets`, md5
`8a50b3187bcec222d44d882680f2b50d`) and steps 3 to 7 below applied in order. Result:

- All three zones deploy (snapshot objects: Zeltros 3,588, Kashyyyk 1,427, Mustafar 3,760; fares to 13 planets).
  No new Lua or template errors compared with the live log, except one Kashyyyk template warning
  (`thm_kash_rodian_bannerpole_s01`: base `object/static/base/static_flagpole_base.iff` not found).
- `planets/all`: **80 passed, 4 failed.** The 4 are scenario problems, not bundle problems: `kashyyyk-travel`
  buys at Kachirho from the shuttle pad, out of the terminal's 8 m range (`@travel:too_far`), which fails its next
  two checks too; `nge-wildlife`'s last walk on Mustafar is set back 40 m by the server (its creature check passes).
  The same Kachirho purchases from beside the terminal: 6 of 6 passed (no route to Mustafar, ticket to Naboo,
  shuttle ride home).
- Found and fixed on the way: uncommenting `"zeltros"` after `"yavin4"` broke `config.lua` (no comma). Fixed in
  `4c97902043`.
- With `972c4020b6` and the native resource table (step 7b): `NativePool updating: Spawned 126`, no warnings.

## What is in the bundle

Seven commits in SWGEmu-Solo. Take **only** these; the business commits between them (`2bd9e70718`, `b37467d47a`,
`8e16dc1dcd`, `9f7b812ff9`, `092da70e87`) and other work are not part of it.

| Commit | What |
|---|---|
| `4de39f9373` | Zeltros: planet Lua, `ExtraPlanets` list, commented `config.lua` lines, Zeltros object templates |
| `a32c6406be` | Kashyyyk and Mustafar: planet Lua, spawns, travel screenplay; **C++** crash fixes |
| `391483feef` | **C++** `/purchaseTicket` with `_` in planet names (needed for `kashyyyk_main`) |
| `3b18ee9305` | Kashyyyk and Mustafar creatures and lairs; **C++** `/teleport` ground height |
| `7977ccd531` | Zeltros creatures, town NPCs, missions, resource/bounty/fishing/GCW lists (gated by `ZonesEnabled`) |
| `4c97902043` | `config.lua`: comma after `"yavin4"` so the planet line can be uncommented |
| `972c4020b6` | `resource_manager.lua`: Kashyyyk and Mustafar join the resource zones too (gated); docs |

C++ files (5), relative to `MMOCoreORB/src`:

```
server/zone/managers/planet/PlanetManagerImplementation.cpp      (a32c6406be: skip snapshot objects without a server template)
templates/appearance/DetailAppearanceTemplate.cpp                (a32c6406be: CU/NGE LOD child paths)
templates/appearance/DetailAppearanceTemplate.h                  (a32c6406be)
server/zone/objects/creature/commands/PurchaseTicketCommand.h    (391483feef)
server/zone/objects/creature/commands/TeleportCommand.h          (3b18ee9305)
```

Other C++ files that differ between the checkout and live (`swg server compare src`) are **not** planet work and
stay out: `ZoneServerImplementation.cpp`, `GamblingManagerImplementation.cpp`, `LootCommand.h`, `ServerCommand.h`
and the business files (`BusinessManager.*`, `BusinessDataComponent.h`, `BusinessSuiCallback.h`,
`ServerBusinessCommand.h`, `BusinessOperationsMath.h`, `FactoryObjectImplementation.cpp`).

Scripts: every file the commits touch under `MMOCoreORB/bin/scripts` (79 files, 78 synced in step 3; list them with
the command in step 3). Never sync `managers/resource_manager_spawns.lua` (the server writes it).

## Checklist

All commands run in `DevKit` (Git Bash), with `SWG_ACTOR` set to whoever runs them.

### 0. Before

- [ ] No player on the server (or warn them: the restart is about 10 minutes with the build).
- [ ] The checkout has nothing uncommitted on the bundle files and no newer commit on them:

```bash
cd ../SWGEmu-Solo
FILES=$(git show --name-only --format= 4de39f9373 a32c6406be 391483feef 3b18ee9305 7977ccd531 4c97902043 972c4020b6 -- MMOCoreORB | sort -u)
git status --short -- $FILES          # expect only custom_scripts/object/serverobjects.lua (see step 4)
git log --oneline 972c4020b6..HEAD -- $FILES   # expect nothing; if a commit shows up, read it before going on
cd ../DevKit
```

`swg server sync` copies the working copy, so any other uncommitted edit on these files would go live with the
bundle. If the status shows one (on 12-10 23:30: `custom_scripts/mobile/nge_planets/serverobjects.lua` and
`custom_scripts/screenplays/screenplays.lua`, the Kachirho/Mensix NPC work in progress), its author commits and
tests it first, or parks it, before step 3.

### 1. Backup

- [ ] `./swg backup create --label before-planets` and `./swg backup verify <id>`.

### 2. C++ (build on live)

- [ ] `./swg server sync src server/zone/managers/planet/PlanetManagerImplementation.cpp templates/appearance/DetailAppearanceTemplate.cpp templates/appearance/DetailAppearanceTemplate.h server/zone/objects/creature/commands/PurchaseTicketCommand.h server/zone/objects/creature/commands/TeleportCommand.h --yes`
- [ ] `./swg server build --yes`. Wait for it to finish (about 6 minutes with ccache) and check
      `./swg server log build` ends without errors. The server keeps running on the old binary until step 8.

### 3. Lua

```bash
S=$(cd ../SWGEmu-Solo && git show --name-only --format= 4de39f9373 a32c6406be 3b18ee9305 7977ccd531 972c4020b6 -- MMOCoreORB/bin/scripts \
    | sort -u | sed 's#^MMOCoreORB/bin/scripts/##' | grep -v '^custom_scripts/object/serverobjects.lua$')
./swg server sync scripts $S --yes
```

Two of these files also carry a one-line Galactic Guide comment that live never got
(`custom_scripts/mobile/serverobjects.lua`, `custom_scripts/screenplays/screenplays.lua`). Comments only; harmless.

### 4. Object templates (install-mod)

- [ ] `./swg tre install-mod zeltros --yes`, `./swg tre install-mod kashyyyk --yes`, `./swg tre install-mod mustafar --yes`.
      Each copies `mods/<mod>/server/custom_scripts/object/<mod>/` into the checkout and switches on its include
      in `custom_scripts/object/serverobjects.lua` (Zeltros ships commented; the other two get a new line).
- [ ] Sync them: `./swg server sync scripts custom_scripts/object/serverobjects.lua $(cd ../SWGEmu-Solo/MMOCoreORB/bin/scripts && find custom_scripts/object/zeltros custom_scripts/object/kashyyyk custom_scripts/object/mustafar -name '*.lua') --yes`
      (the checkout's include list is live's plus these three lines; check with `./swg server diff scripts custom_scripts/object/serverobjects.lua`).

### 5. `ExtraPlanets`

- [ ] In the checkout's `bin/scripts/managers/planet/planet_manager.lua`, the list at the end becomes
      `"zeltros", "kashyyyk_main", "mustafar",` (one per line). Sync: `./swg server sync scripts managers/planet/planet_manager.lua --yes`.

### 6. `config.lua`

In the checkout's `bin/conf/config.lua`:

- [ ] `ZonesEnabled`: `--"zeltros",` becomes `"zeltros", "kashyyyk_main", "mustafar",`.
- [ ] `TreFiles`: `--"zeltros.tre",` becomes `"planets_registry.tre", "mustafar.tre", "kashyyyk.tre", "zeltros.tre",`
      (first in the list, above `"nge_tcg.tre"`).
- [ ] `./swg server sync conf config.lua --yes`.

### 7. TREs (same files on client and server)

| TRE | md5 |
|---|---|
| `DevKit/mods/planets_registry/planets_registry.tre` | `66b82ac91bf9ca8cbde27242972d7412` |
| `DevKit/mods/mustafar/mustafar.tre` | `bc2ea4ebed34ea094e79c02df446ef81` |
| `DevKit/mods/kashyyyk/kashyyyk.tre` | `2e43c0df3fd86c806478551a0436c6af` |
| `DevKit/mods/zeltros/zeltros.tre` | `26c839fd5d06910132d1be4e02c5404d` |

- [ ] **Server**: copy the four into `/home/swgemu/tre` and into SWGSPProject's `tre` folder.
- [ ] **Client** (both client folders, `swgemu_live.cfg`), above `nge_tcg.tre`:

```
maxSearchPriority=40
searchTree_00_40=planets_registry.tre
searchTree_00_39=mustafar.tre
searchTree_00_38=kashyyyk.tre
searchTree_00_37=zeltros.tre
searchTree_00_36=nge_tcg.tre
```

- [ ] `./swg tre audit` (client and server see the same stack).

### 7b. Native resources (optional, owner's call)

Without this the three planets get the shared resource pools but no planet-specific ones, and the server logs 42
`Couldn't spawn resource type in NativePool` warnings per planet. To add them (see ADDING-A-PLANET.md, "Native
resources"; tested in the rehearsal):

- [ ] `python mods/resource_natives.py mods/planets_registry/files/datatables/resource/resource_tree.iff zeltros:Zeltros kashyyyk_main:Kashyyykian mustafar:Mustafarian`
      (md5 `4e471f0300a3f790886e252031c88bfa`), rebuild `planets_registry.tre`, and install that TRE in step 7
      instead of the one above (new md5). Client and server must get the same file.
- Once players hold these resources, keep the rows: removing them orphans the spawns.

### 8. Restart and check

- [ ] `./swg server restart --yes`.
- [ ] `core3.log` (`./swg server log core3`):
  - `Ground Zone: Zeltros deployed.`, `Kashyyyk_main deployed.`, `Mustafar deployed.`
  - `[PlanetManager zeltros] INFO - Loaded ... client objects from world snapshot.` (1,855 top-level objects in
    parallel loading, 3,588 with children), and the same line for the other two.
  - No `ERROR in Lua config` or template-load errors. Expected warnings without step 7b: 126 lines
    `Couldn't spawn resource type in NativePool: <type>_<zone>` (42 per planet). With 7b:
    `NativePool updating: Spawned 126`.
  - `[PlanetManager kashyyyk_main]` 1,427 and `[PlanetManager mustafar]` 3,760 snapshot objects.
- [ ] `./swg test run planets/all` (the first scenario waits out the 5-minute shuttle boot delay; about 15
      minutes). Expected: everything passes except the known scenario problems listed under "Rehearsed" above,
      unless `kashyyyk-travel` and `nge-wildlife` have been fixed by then. The tester should be alive: the
      Mustafar creatures can kill it at the end of the run, and a dead tester cannot buy tickets on the next run
      (log in and clone, or use another tester with `--as`).
- [ ] In game: a starport ticket terminal shows the three planet buttons; ride to each once.

### Undo

Put the `--` back in `config.lua` (`ZonesEnabled` and `TreFiles` lines), take the three names out of
`ExtraPlanets`, sync, restart. The Lua and C++ can stay: everything planet-specific is gated on `ZonesEnabled` and
the C++ fixes are safe for the stock planets. Take the four TREs out of the client cfg. Players standing on one of
the planets need a GM teleport. Full undo: restore the step 1 backup.

---

# Phase 2 (Hoth)

Separate from phase 1 above: nothing in phase 1 changes, and phase 1's four TREs keep their md5s. Do phase 1 first
(Hoth needs its C++: `391483feef` for the `_` in `Scavenger_Starport` tickets, `a32c6406be` for the snapshot
loader). Planet doc: [HOTH.md](HOTH.md).

Rehearsed 2026-12-10 23:35 in the same sandbox (`planets-rehearsal`, phase 1 already applied, same core3), steps
H3 to H7b below: `Ground Zone: Hoth deployed`, 94 snapshot objects, fares to 14 planets, `NativePool updating:
Spawned 42`, no new Lua or template errors. `planets/hoth-arrive` 7/7, `planets/hoth-travel` 11/11.

One commit in SWGEmu-Solo: `6b078822b6` (Lua and `config.lua` only, no C++).

### H0. Before

```bash
cd ../SWGEmu-Solo
FILES=$(git show --name-only --format= 6b078822b6 -- MMOCoreORB | sort -u)
git status --short -- $FILES                  # expect nothing
git log --oneline 6b078822b6..HEAD -- $FILES  # expect nothing; read any commit that shows up
cd ../DevKit
```

### H1. Backup

- [ ] `./swg backup create --label before-hoth` and `./swg backup verify <id>`.

### H3. Lua

```bash
S=$(cd ../SWGEmu-Solo && git show --name-only --format= 6b078822b6 -- MMOCoreORB/bin/scripts \
    | sed 's#^MMOCoreORB/bin/scripts/##')
./swg server sync scripts $S --yes
```

(10 files: `extra/hoth.lua`, `hoth_regions.lua`, `custom_scripts/mobile/hoth/` (4), and the Hoth lines in
`weather_manager.lua`, `city_manager.lua`, `resource_manager.lua`, `custom_scripts/mobile/serverobjects.lua`.)

### H4. Object template (install-mod)

- [ ] `./swg tre install-mod hoth --yes` (the frozen tauntaun prop in the ice caves), then
      `./swg server sync scripts custom_scripts/object/serverobjects.lua $(cd ../SWGEmu-Solo/MMOCoreORB/bin/scripts && find custom_scripts/object/hoth -name '*.lua') --yes`.

### H5. `ExtraPlanets`

- [ ] Add `"hoth",` after `"mustafar",` in `planet_manager.lua`'s `ExtraPlanets`; sync
      `managers/planet/planet_manager.lua`.

### H6. `config.lua`

- [ ] `ZonesEnabled`: `--"hoth",` becomes `"hoth",`.
- [ ] `TreFiles`: `--"planets_registry_hoth.tre", "hoth.tre",` becomes `"planets_registry_hoth.tre", "hoth.tre",`
      and must stay **above** `"planets_registry.tre"` (first in the list).
- [ ] `./swg server sync conf config.lua --yes`.

### H7. TREs (same files on client and server)

Install **both**, and keep phase 1's four. `planets_registry_hoth.tre` goes above `planets_registry.tre` and
hides its shared tables (each one is a superset); do not replace or rebuild `planets_registry.tre`.

| TRE | md5 |
|---|---|
| `DevKit/mods/planets_registry_hoth/planets_registry_hoth.tre` | `83bec8cc922b0209e366079d63713771` |
| `DevKit/mods/hoth/hoth.tre` | `80e616ec8408f209cf9908d4d4eb23ae` |

- [ ] **Server**: copy both into `/home/swgemu/tre` and into SWGSPProject's `tre` folder.
- [ ] **Client** (both client folders, `swgemu_live.cfg`):

```
maxSearchPriority=42
searchTree_00_42=planets_registry_hoth.tre
searchTree_00_41=hoth.tre
searchTree_00_40=planets_registry.tre
searchTree_00_39=mustafar.tre
searchTree_00_38=kashyyyk.tre
searchTree_00_37=zeltros.tre
searchTree_00_36=nge_tcg.tre
```

- [ ] `./swg tre audit`.

### H7b. Native resources (optional, owner's call)

Same decision as phase 1's 7b. `DevKit/state/resource-natives-hoth/resource_tree.iff` (md5
`041cf85cd3c3514e77e544d5d5573a33`) is phase 1's natives file plus 45 Hoth rows (the phase-1 rows unchanged), so it
works whether or not 7b was done (if it was not, it also brings the three phase-1 planets' natives). To use it: copy
it to `mods/planets_registry_hoth/files/datatables/resource/resource_tree.iff`, rebuild
`planets_registry_hoth.tre` (`swg tre build mods/planets_registry_hoth/files -o mods/planets_registry_hoth/planets_registry_hoth.tre`)
and install that one in H7 (new md5). Without it: 42 `Couldn't spawn resource type in NativePool: <type>_hoth`
warnings, harmless.

### H8. Restart and check

- [ ] `./swg server restart --yes`.
- [ ] `core3.log`: `Ground Zone: Hoth deployed.`, `[PlanetManager hoth] INFO - Loaded 94 client objects from world
      snapshot.`, `Loaded travel fares to 14 planets` (every planet), no `ERROR in Lua config`.
- [ ] `./swg test run planets/shuttles-ready planets/hoth-arrive planets/hoth-travel` (or the whole `planets/all`,
      which now includes both). Expected: all pass.
- [ ] In game: the ticket terminal's galaxy map shows Hoth (white sphere) at the bottom left; ride there once.

### H-Undo

`--` back on the two `config.lua` lines, `"hoth"` out of `ExtraPlanets`, sync, restart; take
`planets_registry_hoth.tre` and `hoth.tre` out of the client cfg (`maxSearchPriority=40`). Phase 1 is untouched by
this. Players on Hoth need a GM teleport.

---

# Phase 3 (Chandrila)

Separate from phases 1 and 2 above: nothing in them changes, and their six TREs keep their md5s. Do phases 1 and 2
first; `planets_registry_chandrila.tre` is a superset of `planets_registry_hoth.tre` (Hoth included), so it assumes
Hoth is installed. Planet doc: [CHANDRILA.md](CHANDRILA.md).

Rehearsed 2026-12-11 in the same sandbox (`planets-rehearsal`, phases 1 and 2 already applied, same core3, plus the
Kachirho/Mensix town work `733de171c0`), steps C3 to C7b below: `Ground Zone: Chandrila deployed`, 748 snapshot
objects, fares to 15 planets, `NativePool updating: Spawned 42`, no new Lua or template errors. Results:
`planets/chandrila-arrive` 15/15, `planets/chandrila-travel` 13/13; the whole `planets/all` (phases 1 to 3 and the
Kachirho/Mensix towns) 166/169, the 3 misses being Zeltros shuttle and ticket-collector targets while those
shuttles were away (`planets/zeltros-arrive` alone right after: 19/19).

One commit in SWGEmu-Solo: `d7733a3e20` (Lua and `config.lua` only, no C++, no new object templates).

### C0. Before

```bash
cd ../SWGEmu-Solo
FILES=$(git show --name-only --format= d7733a3e20 -- MMOCoreORB | sort -u)
git status --short -- $FILES                  # expect nothing
git log --oneline d7733a3e20..HEAD -- $FILES  # expect nothing; read any commit that shows up
cd ../DevKit
```

### C1. Backup

- [ ] `./swg backup create --label before-chandrila` and `./swg backup verify <id>`.

### C3. Lua

```bash
S=$(cd ../SWGEmu-Solo && git show --name-only --format= d7733a3e20 -- MMOCoreORB/bin/scripts \
    | sed 's#^MMOCoreORB/bin/scripts/##')
./swg server sync scripts $S --yes
```

(17 files: `extra/chandrila.lua`, `chandrila_regions.lua`, `screenplays/cities/chandrila.lua`,
`custom_scripts/mobile/chandrila/` (6), and the Chandrila lines in `weather_manager.lua`, `city_manager.lua`,
`resource_manager.lua`, `fishing_manager.lua`, `mission/mission_manager.lua`, `gcw_manager.lua`,
`custom_scripts/mobile/serverobjects.lua`, `screenplays/screenplays.lua`.)

There is no C4: Chandrila needs no object templates.

### C5. `ExtraPlanets`

- [ ] Add `"chandrila",` after `"hoth",` in `planet_manager.lua`'s `ExtraPlanets`; sync
      `managers/planet/planet_manager.lua`.

### C6. `config.lua`

- [ ] `ZonesEnabled`: `--"chandrila",` becomes `"chandrila",`.
- [ ] `TreFiles`: `--"planets_registry_chandrila.tre", "chandrila.tre",` becomes
      `"planets_registry_chandrila.tre", "chandrila.tre",` and must stay **above** `"planets_registry_hoth.tre"`
      (first in the list).
- [ ] `./swg server sync conf config.lua --yes`.

### C7. TREs (same files on client and server)

Install **both**, and keep phases 1 and 2. `planets_registry_chandrila.tre` goes above `planets_registry_hoth.tre`
and hides its shared tables; do not replace or rebuild the older registries.

It also moves Mustafar's galaxy-map button from 440,300 to 421,300: phase 1 put its label 19 px past the map
frame, and the top registry's `ui_ticketpurchase.inc` is the one the client uses (2026-12-11).

| TRE | md5 |
|---|---|
| `DevKit/mods/planets_registry_chandrila/planets_registry_chandrila.tre` | `980a007a1b59a0478660cfe510a52401` |
| `DevKit/mods/chandrila/chandrila.tre` | `2f999851e34f86d8e89faa38dd2b4822` |

- [ ] **Server**: copy both into `/home/swgemu/tre` and into SWGSPProject's `tre` folder.
- [ ] **Client** (both client folders, `swgemu_live.cfg`):

```
maxSearchPriority=44
searchTree_00_44=planets_registry_chandrila.tre
searchTree_00_43=chandrila.tre
searchTree_00_42=planets_registry_hoth.tre
searchTree_00_41=hoth.tre
searchTree_00_40=planets_registry.tre
searchTree_00_39=mustafar.tre
searchTree_00_38=kashyyyk.tre
searchTree_00_37=zeltros.tre
searchTree_00_36=nge_tcg.tre
```

- [ ] `./swg tre audit`.

### C7b. Native resources (optional, owner's call)

Same decision as 7b and H7b. `DevKit/state/resource-natives-chandrila/resource_tree.iff` (md5
`e434c5c6df2a41d6a90494c341e1c564`) is the phase-2 natives file plus 45 Chandrila rows (its 905 rows unchanged). To
use it: copy it to `mods/planets_registry_chandrila/files/datatables/resource/resource_tree.iff`, rebuild
`planets_registry_chandrila.tre` (`swg tre build mods/planets_registry_chandrila/files -o mods/planets_registry_chandrila/planets_registry_chandrila.tre`)
and install that one in C7 (new md5). Without it: 42 `Couldn't spawn resource type in NativePool: <type>_chandrila`
warnings, harmless.

### C8. Restart and check

- [ ] `./swg server restart --yes`.
- [ ] `core3.log`: `Ground Zone: Chandrila deployed.`, `[PlanetManager chandrila] INFO - Loaded 748 client objects
      from world snapshot.`, `Loaded travel fares to 15 planets` (every planet), no `ERROR in Lua config`.
- [ ] `./swg test run planets/shuttles-ready planets/chandrila-arrive planets/chandrila-travel` (or the whole
      `planets/all`). Expected: all pass.
- [ ] In game: the ticket terminal's galaxy map shows Chandrila (green and brown sphere) just below Corellia; ride
      there once. Preview of the map with every button: `DevKit/state/galaxy-map/planets_registry_chandrila.png`.

### C-Undo

`--` back on the two `config.lua` lines, `"chandrila"` out of `ExtraPlanets`, sync, restart; take
`planets_registry_chandrila.tre` and `chandrila.tre` out of the client cfg (`maxSearchPriority=42`). Phases 1 and 2
are untouched by this. Players on Chandrila need a GM teleport.

---

# Phase 1b (Kashyyyk and Mustafar towns)

Written 2026-12-11. Additions to phase 1 that were committed after its checklist was written. Phase 1's text is
left as it was; where 1b changes one of its values, it says so here. **One phase-1 TRE changes: `kashyyyk.tre`**
(see 1b-7). The other three keep their md5s.

| Where | Commit | What |
|---|---|---|
| SWGEmu-Solo | `733de171c0` | Kachirho and Mensix town life (`custom_scripts/screenplays/planets/nge_planets_towns.lua`: guards, traders, villagers, a cantina crowd, and the bank, bazaar and mission terminals the snapshots lack), 7 town mobiles, destroy missions for both planets (`custom_scripts/mobile/nge_planets/missions.lua`), two include lines. Lua only. |
| DevKit | `78b2267` | `swg tre finish` writes `.../base/...` templates first, so `install-mod kashyyyk` now registers the custom flagpole base before `thm_kash_rodian_bannerpole_s01` (the one Kashyyyk warning in the phase-1 rehearsal is gone); the Kashyyyk and Mustafar scenarios (`kashyyyk-travel` now buys inside the starport cell, `nge-towns`, `nge-sweep`). |
| SWGEmu-Solo | `834ee2910a` | Mustafar landing deck. **C++:** a per-planet `floorCollisionRange` (`PlanetManager.idl`, `PlanetManagerImplementation.cpp`, `CollisionManager.cpp`). It defaults to 128 m, as stock, and can only be raised (max 512). Mustafar sets 200, so the Mensix deck (up to 150 m from the facility centre) has floor collision. **Lua:** `managers/planet/extra/mustafar.lua` (travel point moved onto the deck, `-2480 1656`, z 241, and `floorCollisionRange = 200`), `custom_scripts/screenplays/planets/nge_planets_travel.lua` (shuttle, collector and terminal moved with it), `nge_planets_towns.lua` (pad guards moved). |
| SWGEmu-Solo | `c0cc21808f` | Docs only (`MUSTAFAR.md`). |
| DevKit | `cd2e0ec` | `scenarios/planets/mustafar-pad.json` (new), and `mustafar-travel` landing window moved to the new point. |
| DevKit (mod build, not in git) | - | `mods/kashyyyk/kashyyyk.tre` rebuilt by the Kashyyyk agent: terrain shader fixes in `terrain/kashyyyk_main.trn` and `terrain/kashyyyk_north_dungeons.trn`, plus 13 new files for the dead-bush flora (3 `.apt`, 3 `.msh`, 3 `.sht`, 4 `.dds`). New md5 in 1b-7. |

Not part of 1b: `10ae99d29d` (SWGEmu-Solo) and `444468b` (DevKit) add the optional `space_kashyyyk` zone. Its TRE
(`DevKit/mods/space_kashyyyk/space_kashyyyk.tre`) is a separate install; see `SPACE-ZONES.md`. The commit also adds a
`jtlLaunchPoint` line to `managers/planet/extra/kashyyyk_main.lua`, a phase-1 file that phase 1's step 3 syncs. That
line is harmless while `space_kashyyyk` is off: a launch from Kachirho finds no zone and does nothing, as before. The
new `managers/space/regions/space_kashyyyk_regions.lua` is only read when the zone is on, so 1b does not sync it.

**1b goes with phase 1, not after it.** Phase 1's step 3 syncs the working copy, and two of its files,
`custom_scripts/mobile/nge_planets/serverobjects.lua` and `custom_scripts/screenplays/screenplays.lua`, now carry
1b's include lines. Synced without 1b's new files, those includes fail, and a failed include stops the rest of the
template load. The towns themselves only start when `kashyyyk_main`/`mustafar` are in `ZonesEnabled`.

## Read before phase 1: later phases share files with it

The same applies to phases 2 and 3. Phase 1's step 3 also syncs `custom_scripts/mobile/serverobjects.lua` (now
including `custom_scripts/mobile/hoth/` and `.../chandrila/`) and `screenplays/screenplays.lua` (now including
`cities/chandrila.lua`), plus manager files with Hoth and Chandrila rows (those rows are data, gated by
`ZonesEnabled`, harmless). So in phase 1's step 3, **also sync every file that phases 1b, 2 and 3 add**. They are
inert until their zone is switched on: the planet tables load only for zones in `ExtraPlanets`/`ZonesEnabled`, the
screenplays check `isZoneEnabled`, and the mobiles are templates only.

Tested 2026-12-11 in `planets-rehearsal`: phases 1, 1b, 2 and 3 applied, with `"hoth"` and `"chandrila"` switched
off in `ZonesEnabled` and `ExtraPlanets`. 15 zones deployed, no line about Hoth or Chandrila in the log, no new
errors, no flagpole warning. Phases 2 and 3 later re-sync these files (same content); that is harmless.

Phase 4 (Nal Hutta, `eb48817fc9`) works the same way: it adds include lines for `custom_scripts/mobile/hutta/` and
`cities/hutta.lua` to the same two files, so its 27 new files are in the 1b-3 list too. Its city screenplay checks
`isZoneEnabled("hutta")` like Chandrila's.

### 1b-0. Before (instead of phase 1's step 0 `git log` expectation)

`git log --oneline 972c4020b6..HEAD -- $FILES` now lists `733de171c0` and `834ee2910a` (1b), `6b078822b6` (Hoth),
`d7733a3e20` (Chandrila), `eb48817fc9` (Nal Hutta), `10ae99d29d` (the `space_kashyyyk` launch-point line, see
above) and `1839f8c5ad` (the Kashyyyk instance zones' include line, see "Optional: Kashyyyk instance zones" below).
Those seven are expected (checked 2026-12-11); read any other commit that shows up.

**Addition to step 0: uncommitted C++ in the bundle's files (checked 2026-12-11, after the phase 1 + 1b deploy).**
`swg server sync` copies the working file, so check
`git -C ../SWGEmu-Solo diff --stat -- MMOCoreORB/src/server/zone/managers/collision MMOCoreORB/src/server/zone/managers/planet`
before any later sync of these files. Leave other sessions' hunks alone; their owners commit them or park them.

| File | Uncommitted change | Owner |
|---|---|---|
| `managers/collision/CollisionManager.cpp` | Lair meshes no longer block line of sight (`isLairObject()` skip in `checkLineOfSight`, 5 lines) | The SWG Ghosts bug-fix port session of 2026-12-10, fix 3 in `Reference Library/ghosts-deep-dive/06-bugfix-port.md`. That note says the fix has been **live since 2026-12-10 17:27** (owner OK) but is not committed, so live already runs it; it only needs a commit. |

Earlier that night the same three files also held the Kashyyyk agent's `floorMaxAboveGround` work in progress. It is
committed now (`b6541c3b11`; `349927cdba` notes the instance zones need it before they go live).

### 1b-2. C++ (together with phase 1's step 2)

- [ ] Before phase 1's `./swg server build`, also sync the three files of `834ee2910a`:
      `./swg server sync src server/zone/managers/planet/PlanetManager.idl server/zone/managers/collision/CollisionManager.cpp --yes`
      (`PlanetManagerImplementation.cpp` is already in phase 1's list).
- [ ] **Check `CollisionManager.cpp` first.** On 2026-12-11 the checkout had another session's uncommitted
      lair-check hunk in that file, and `swg server sync` copies the working copy. Run
      `git -C ../SWGEmu-Solo diff -- MMOCoreORB/src/server/zone/managers/collision/CollisionManager.cpp`. If it shows
      anything, that hunk is not part of the bundle: its author commits and tests it first, or parks it, before this
      sync. The same goes for `PlanetManagerImplementation.cpp` and `PlanetManager.idl`.
- The `.idl` change regenerates the PlanetManager headers, so the build takes longer than phase 1's step 2 alone. In
  the rehearsal build tree it rebuilt cleanly.

### 1b-3. Lua (together with phase 1's step 3)

```bash
A=$(cd ../SWGEmu-Solo && git show --name-status --format= 733de171c0 6b078822b6 d7733a3e20 eb48817fc9 1839f8c5ad -- MMOCoreORB/bin/scripts \
    | awk '$1=="A"{print $2}' | sort -u | sed 's#^MMOCoreORB/bin/scripts/##')
./swg server sync scripts $A --yes      # 65 new files: 1b (10), Hoth (6), Chandrila (9), Nal Hutta (27), Kashyyyk instances (13)
```

Run this right after phase 1's step 3 and before its step 8 restart. Phase 1's step 3 already syncs 1b's two
include lines (they are in its file list).

### 1b-4. Kashyyyk object templates

- [ ] Phase 1's step 4 (`./swg tre install-mod kashyyyk --yes`) must run from DevKit at `78b2267` or later
      (`git -C ../DevKit log --oneline -1 -- swgkit`); then it already writes the fixed include order. If step 4
      was done before, run it again and sync `custom_scripts/object/kashyyyk/serverobjects.lua`.

### 1b-7. TREs: the new `kashyyyk.tre` (instead of phase 1's step 7 row)

Phase 1's step 7 table lists `kashyyyk.tre` as `2e43c0df3fd86c806478551a0436c6af`. That build is replaced. Install
this one on the client and the server instead:

| TRE | md5 |
|---|---|
| `DevKit/mods/kashyyyk/kashyyyk.tre` | `9340605aa539dd4af842c5d2cdc116b0` |

3,594 files, built 2026-12-11 01:20. An earlier rebuild that night, `e44f119033b4c4613565e61b49557ce1` (two terrain
shaders in `kashyyyk_main.trn`), is replaced by this one, which also adds the plant models two dungeon terrains were
missing. The rehearsal ran on `9340605a...`.

- Same file name, same search-tree slot (`searchTree_00_38`), so nothing else in step 7 changes.
- **No registry rebuild is needed.** `planets_registry.tre` (`66b82ac9...`) and the later registry variants hold no
  Kashyyyk terrain. The changed files (`terrain/kashyyyk_main.trn`, `terrain/kashyyyk_north_dungeons.trn` and the
  dead-bush flora) live only in `kashyyyk.tre`.
- Before copying, run `md5sum DevKit/mods/kashyyyk/kashyyyk.tre`. If it differs from the table, the Kashyyyk mod was
  rebuilt again: use the md5 in the Kashyyyk agent's latest note, not this one.
- The server only reads the terrain for heights. The client needs the same file, or players walk on a different
  ground than the server sees.

### 1b-8. Check (with phase 1's step 8)

- [ ] `core3.log`: no `could not open lua derv: object/static/base/static_flagpole_base.iff`.
- [ ] `./swg test run planets/nge-towns` (also in `planets/all`). Expected: all pass.
- [ ] `./swg test run planets/mustafar-pad`. Expected: 4/4 (arrive on the Mensix deck at z 241, not on the ground
      at z 104).

### 1b-Undo

Phase 1's undo covers it: with `kashyyyk_main` and `mustafar` out of `ZonesEnabled` the towns do not start. To take
1b out alone, sync the two include files back to their `733de171c0^` versions.

The `floorCollisionRange` C++ is inert for every planet that does not set it (128 m, as stock), so it can stay when
phase 1 is undone. The `834ee2910a` Lua and C++ belong together: an older core3 ignores the new field, but then
arrivals at the far end of the Mensix deck can fall through to the ground. Whichever `kashyyyk.tre` is installed,
keep client and server on the same one.

Rehearsal results for 1b (2026-12-11, `planets-rehearsal`): phases 1, 1b (`733de171c0`, `834ee2910a` Lua and C++,
DevKit `78b2267` templates, `kashyyyk.tre` `9340605a...`), 2, 3 and 4 applied, all zones on; core3 rebuilt with
`floorCollisionRange`. Boot: 17 ground zones deployed, no new errors. `planets/all` 189/189 (run of 01:50; earlier
runs 188/189, one scenario bug and one Zeltros object miss, see below), `planets/mustafar-pad` 4/4 (deck at z 240.9; the
south end, 138 m from the building centre, has a floor). Zones-off test (phases 1 to 3, before 1b's C++): 15 zones,
no new errors.

About the scenario timing misses: the planet scenarios now wait up to 20 s for fixed objects. After each GM
teleport, they also check that each shuttle, collector and terminal was sent at all; if one was not, they teleport
1,500 m away and back. Each such re-send shows in the run log. In the 189/189 run none was needed (30 of 30 found
first time). One earlier run had a Zeltros terminal that never reached the test client within 20 s, in the same
place where a ticket collector was missed before.

**Root cause (2026-12-11): a race in the test client, not in Core3.** `core3client` handles each incoming message
as its own task on several worker threads. An object's baseline (which carries its name) was sometimes handled
before its `SceneObjectCreateMessage`, and the name was dropped. The scenarios find shuttles, collectors and
terminals by name, so the object looked missing. This only happened on the first visit to a spot: on later visits
the object was already known. Walking didn't help because the server, rightly, had nothing to re-send.
Evidence, in sandbox `planets-rehearsal` with diagnostic builds:
- Core3 logged the send of every missed object, in the same millisecond as its neighbour, which arrived.
- A fixed client counted 442 names arriving before their create in one run.
- A probe over the 62 stock travel points (`scenarios/planets/teleport-probe.json`) on fresh servers: 1–5 misses
  per run with the old client, 0 with the fixed one.

Real players are not affected: Core3 sends create then baselines in order on one thread, and the SWG client handles
them in order. Fix: SWGEmu-Solo `b162123b0e`, which changes only `MMOCoreORB/src/client/play/PlayEvents.h`. It is
not part of the planet bundle. The kit uses live's `core3client` by default, so the fix takes effect when the owner
next builds core3client on live; until then, `--client-root /opt/swgemu-build/planets/MMOCoreORB` uses the fixed
one. The scenarios keep their re-send checks: they cost nothing when nothing is missing.

## Optional, not part of 1b: Kashyyyk instance zones

`1839f8c5ad` (SWGEmu-Solo) and `abb8f0b` (DevKit scenarios) add six Kashyyyk instance zones as their own zones (dead
forest, hunting grounds, Rryatt Trail, north, south and POB dungeons), all switched off. They are a separate install,
like `space_kashyyyk`; see `KASHYYYK.md` for enabling them (per zone: `ZonesEnabled` + `ExtraPlanets`).

What phase 1 must know about them: the commit adds `includeFile("../custom_scripts/screenplays/planets/kashyyyk_instances.lua")` to
`custom_scripts/screenplays/screenplays.lua`, which phase 1's step 3 syncs. So `kashyyyk_instances.lua` must be synced
too, or the include fails. The 1b-3 command above covers it (its 13 new files are in the list). While the zones are
off the screenplay does nothing: every gate link checks `isZoneEnabled` for both ends, and the planet tables are only
read for zones in `ExtraPlanets`. Not rehearsed in `planets-rehearsal`; the Kashyyyk agent tested it in the
`nge-planets` sandbox (6 scenarios, 4/4 each).

---

# Phase 4 (Nal Hutta)

Separate from phases 1 to 3 above: nothing in them changes, and their TREs keep their md5s. Do phases 1 (with 1b),
2 and 3 first; `planets_registry_hutta.tre` is a superset of `planets_registry_chandrila.tre`. Zone name `hutta`.
Planet doc: [NAL-HUTTA.md](NAL-HUTTA.md).

Rehearsed 2026-12-11 in `planets-rehearsal` (phases 1, 1b, 2 and 3 applied, same core3), steps N3 to N7b below:
`Ground Zone: Hutta deployed`, 281 snapshot objects, fares to 16 planets, `NativePool updating: Spawned 42`, no new
Lua or template errors. Results: `planets/hutta-arrive` and `planets/hutta-travel` pass inside `planets/all`
(189/189, 2026-12-11 01:50).

One commit in SWGEmu-Solo: eb48817fc9 (Lua and `config.lua` only, no C++, no new object templates).

### N0. Before

```bash
cd ../SWGEmu-Solo
FILES=$(git show --name-only --format= eb48817fc9 -- MMOCoreORB | sort -u)
git status --short -- $FILES                  # expect nothing
git log --oneline eb48817fc9..HEAD -- $FILES  # expect nothing; read any commit that shows up
cd ../DevKit
```

### N1. Backup

- [ ] `./swg backup create --label before-nal-hutta` and `./swg backup verify <id>`.

### N3. Lua

```bash
S=$(cd ../SWGEmu-Solo && git show --name-only --format= eb48817fc9 -- MMOCoreORB/bin/scripts \
    | sed 's#^MMOCoreORB/bin/scripts/##')
./swg server sync scripts $S --yes
```

(The new files: `extra/hutta.lua`, `hutta_regions.lua`, `screenplays/cities/hutta.lua`,
`custom_scripts/mobile/hutta/` (24); and the Hutta lines in `weather_manager.lua`, `city_manager.lua`,
`resource_manager.lua`, `fishing_manager.lua`, `mission/mission_manager.lua`,
`custom_scripts/mobile/serverobjects.lua`, `screenplays/screenplays.lua`.) If phase 1 is deployed after this commit,
its step 1b-3 rule applies to these new files too.

### N5. `ExtraPlanets`

- [ ] Add `"hutta",` after `"chandrila",` in `planet_manager.lua`'s `ExtraPlanets`; sync
      `managers/planet/planet_manager.lua`.

### N6. `config.lua`

- [ ] `ZonesEnabled`: `--"hutta",` becomes `"hutta",`.
- [ ] `TreFiles`: `--"planets_registry_hutta.tre", "hutta.tre",` becomes `"planets_registry_hutta.tre", "hutta.tre",`
      and must stay **above** `"planets_registry_chandrila.tre"` (first in the list).
- [ ] `./swg server sync conf config.lua --yes`.

### N7. TREs (same files on client and server)

| TRE | md5 |
|---|---|
| `DevKit/mods/planets_registry_hutta/planets_registry_hutta.tre` | `b7b1822a7f95f33ad4d368f4dba7a085` |
| `DevKit/mods/hutta/hutta.tre` | `e84a08ec8bf4687d1efbe67edf78d95e` |

- [ ] **Server**: copy both into `/home/swgemu/tre` and into SWGSPProject's `tre` folder.
- [ ] **Client** (both client folders, `swgemu_live.cfg`):

```
maxSearchPriority=46
searchTree_00_46=planets_registry_hutta.tre
searchTree_00_45=hutta.tre
searchTree_00_44=planets_registry_chandrila.tre
searchTree_00_43=chandrila.tre
searchTree_00_42=planets_registry_hoth.tre
searchTree_00_41=hoth.tre
searchTree_00_40=planets_registry.tre
searchTree_00_39=mustafar.tre
searchTree_00_38=kashyyyk.tre
searchTree_00_37=zeltros.tre
searchTree_00_36=nge_tcg.tre
```

- [ ] `./swg tre audit`.

### N7b. Native resources (optional, owner's call)

Same decision as 7b (see also [NATIVE-RESOURCES-REVIEW.md](NATIVE-RESOURCES-REVIEW.md)).
`DevKit/state/resource-natives-hutta/resource_tree.iff` (md5 `7b1449cc8b3caecd616d45ff5f72dad3`) is the phase-3
natives file plus 45 Hutta rows (its 950 rows unchanged). To use it: copy it to
`mods/planets_registry_hutta/files/datatables/resource/resource_tree.iff`, rebuild `planets_registry_hutta.tre` and
install that one in N7 (new md5).

### N8. Restart and check

- [ ] `./swg server restart --yes`.
- [ ] `core3.log`: `Ground Zone: Hutta deployed.`, `[PlanetManager hutta] INFO - Loaded 281 client objects from world
      snapshot.`, `Loaded travel fares to 16 planets` (every planet), no `ERROR in Lua config`.
- [ ] `./swg test run planets/shuttles-ready planets/hutta-arrive planets/hutta-travel` (or the whole `planets/all`).
- [ ] In game: the galaxy map shows Nal Hutta (olive sphere) between Talus and Yavin IV; ride there once.

### N-Undo

`--` back on the two `config.lua` lines, `"hutta"` out of `ExtraPlanets`, sync, restart; take
`planets_registry_hutta.tre` and `hutta.tre` out of the client cfg (`maxSearchPriority=44`). Phases 1 to 3 are
untouched. Players on Nal Hutta need a GM teleport.
