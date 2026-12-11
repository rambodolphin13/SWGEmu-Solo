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

| TRE | md5 |
|---|---|
| `DevKit/mods/planets_registry_chandrila/planets_registry_chandrila.tre` | `5a4a2ad741c56d7b726a4e75e2a26e42` |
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
