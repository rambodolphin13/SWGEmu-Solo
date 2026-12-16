# NGE terrain (PTAT 0015): what it would take to use NGE planet files as shipped

Scoping pass, Claude, 2026-12-16 (owner asked: "could we make our client see [the NGE layers] so then its just a
copy paste?"). Goal 7, ISSUES SWG-122. The scoping below was written before any code; the server half has since been
ported and tested in a test server (section "Server half" at the end), and Codex has the client half (SWG-122).

## Short answer

Yes, it can be done, and the server half is largely written already (Stardust 3, AGPL, same licence as Core3). The
client half is new work in our rebuilt client (Codex lane). Once both read the format the same way, the NGE
`.trn` files for Mustafar, Kashyyyk and even the NGE Tatooine can be dropped in as shipped.

It does **not** fix SWG-121 (the client falling through the Mensix deck). That is building floor collision, not
terrain.

## What the NGE files use that ours don't

Census of every versioned form, our copy against the SWG Source (NGE) copy (`swg tre`, library view):

| File | Ours | NGE (SWG Source) |
| --- | --- | --- |
| `terrain/mustafar.trn` | PTAT 0014, 1.25 MB (`mtg_planets.tre`) | PTAT 0015, 3.6 MB (`patch_41_shared_00.tre`) |
| `terrain/kashyyyk_main.trn` | PTAT 0014, 1.07 MB | PTAT 0015, 1.2 MB (`patch_33_shared_00.tre`) |
| `terrain/tatooine.trn` | PTAT 0014, 1.19 MB | PTAT 0015, 3.7 MB (`hotfix_59_shared_00.tre`) |

Forms (type and version) that appear only in the NGE copies, with counts (Mustafar / Kashyyyk / Tatooine):

| Form | Meaning (from Stardust 3's reader notes) | Must | Kash | Tat |
| --- | --- | --- | --- | --- |
| PTAT 0015 | header + a "legacy map" flag; trailing static-flora maps | 1 | 1 | 1 |
| PIMP 0000, PFPM | packed integer / fixed-point maps: NGE static flora placement | yes | yes | yes |
| ARIB 0005 | ribbon: sloped water surfaces (lava on Mustafar); does not change height | 33 | - | - |
| AROA 0006 | road with height lists and a fixed-height flag (changes height) | 22 | - | 12 |
| BPOL 0007 / BREC 0004 / BPLN 0003 | boundaries; 0007/0004 carry a water type (0 water, 1 lava) | 172/103/10 | 25/5/- | 60/33/34 |
| FBIT 0001 | bitmap filter with a gain term | 23 | 8 | 3 |
| RGRP 0004 | radial (far flora) group: max width/height, aspect flag | 1 | 1 | 1 |
| ACRH 0000, ASRP 0001 | colour ramp by height, shader replace (Tatooine only) | - | - | 1 each |

## Who reads what today

| Form | Our client (`swg-ninja-client`, `shared/terrain/TerrainLoader.cpp`) | Our Core3 (`src/terrain`) | Stardust 3 Core3 |
| --- | --- | --- | --- |
| PTAT 0015 | no (0013/0014) | no (`//case '0015': TODO`) | yes |
| PIMP / PFPM static flora | no | no | yes (16 m grid, per-tile random, coordinate hash) |
| ARIB 0005 | no | no | yes (water/lava surfaces) |
| AROA 0006 | no (0000..0005) | no | yes |
| BPOL 0007 | yes (marked "not in original exe") | no (0005) | yes |
| BREC 0004 | yes | no (0002/0003) | yes |
| BPLN 0003 | no (0001) | no (0001) | yes |
| FBIT 0001 | no (0000) | no (0000) | yes |
| RGRP 0004 | no (0003) | no (0003) | yes |
| ACRH 0000 / ASRP 0001 | yes | yes (classes exist; versions not checked) | yes |
| lava water rendering | no (reads the water type, never draws lava) | n/a | n/a |

Stardust 3 says its client runtime is unchanged: its players use an NGE-era client that already reads 0015. Our
client is a pre-CU reconstruction, so the client half has no ready source.

## Work, in order

1. **Server (Core3), port from Stardust 3.** Its doc `MMOCoreORB/doc/NGEAssetCompatibility.md` lists the files:
   `src/terrain/` (readers above, StaticFlora, PackedTerrainMap, TerrainWaterSurface), `src/pathfinding/`,
   `GroundZoneImplementation.cpp`, `CollisionManager.cpp`, tests in `src/tests/NgeTerrainTest.cpp`. Our terrain folder
   is still close to stock, so the port should be mostly mechanical; `CollisionManager.cpp` needs a careful merge with
   our SWG-121 change. Test in a sandbox: heights at a grid of points, 0014 planets unchanged.
2. **Client (Codex lane), new code in `swg-ninja-client`.**
   - Loader: accept PTAT 0015, AROA 0006, BPLN 0003, FBIT 0001, RGRP 0004, ARIB 0005, PIMP/PFPM (small, the loader is
     table-driven by version).
   - Generator: AROA 0006 height lists and fixed ramps, FBIT gain. These change **heights**, so they must match the
     server exactly or players float or sink (the bug class we keep hitting). ARIB and static flora do not change
     height.
   - Rendering: ribbon water surfaces and the lava water type (new shader path), and NGE static flora from the packed
     maps (else Mustafar has no rocks or plants where NGE placed them; static collidable flora also blocks movement,
     so client and server should agree).
3. **Assets.** The NGE files name shader families, flora and textures. Check every one exists in our client TREs
   (`swg tre planet check` style) and harvest what is missing.
4. **Swap the files** one planet at a time (Mustafar first), each as a pending mod in a layer, with the client and
   server built from the same reader.

## Rough size

- Server port and sandbox tests: about a day of agent work.
- Client loader: small. Generator height parts: moderate, and must be checked against the server point by point.
  Lava/ribbon rendering and packed static flora: the largest part, several days, and only checkable in the real
  client.
- Doing the server alone gains nothing visible (the client would still show the 0014 world) and risks mismatches, so
  the two halves should ship together.

## Notes and open points

- Provenance: Stardust 3's doc says its layouts were checked against a local `client-tools` source tree. Its code is
  AGPL like Core3; whether that history matters for us is the owner's call.
- Not checked: whether our Kashyyyk zones (the `kashyyyk_*` sub-zones) have NGE 0015 copies too; the exact
  Mensix-area height difference between our 0014 and NGE 0015 Mustafar.
- Not checked: how Stardust 3's flora random generator compares with our client's ("the shared legacy terrain random
  implementation stays", per its doc).

## Server half: ported and tested in a test server (Claude, 2026-12-16 15:00-15:50). Not live

Owner: "yes start the server half". Patch and notes: `DevKit/state/nge-terrain/` (local, not in git):
`nge-terrain-port.diff` (39 files, applies clean to the checkout), README, the probe screenplay, the build script.

**What was taken from Stardust 3** (commit 29cbdcbac1, branch unstable, 2026-12-14):
- `src/terrain/` whole: the 0015 readers above, StaticFlora (PIMP/PFPM placement), PackedTerrainMap,
  TerrainWaterSurface, AffectorRibbon, the passability query. Its buildout-data hooks in TerrainManager were left out
  (they need its snapshot code, which we have not taken).
- `src/pathfinding/` 4 files: ribbon water and lava in navmeshes, NGE static flora as navmesh obstacles.
- `GroundZoneImplementation.cpp`: objects clear NGE static flora around them (their clearFloraRadius).
- `CollisionManager.cpp`: only its static flora collision (movement, line of sight, sphere, floor queries),
  hand-merged into ours. Its vehicle-patrol code was left out; our SWG-121 floor helper and Kashyyyk canopy rule stay.
- `tests/NgeTerrainTest.cpp`, minus one object-template test that belongs to its buildout work.

**Results** (build in ~/biz-build from live source + the patch; clang-19, no warnings; test server ngeterr from the
live backup, slot 3):
- Unit tests: 19 NgeTerrain + 3 TerrainManager pass (run before the out-of-scope test was removed). The stock BasicTerrainTest cannot run in a scratch folder
  (needs the server config and archives) for any build.
- Old planets: the server floor height (getWorldFloor: terrain + buildings) on a 500 m grid of all 16 enabled ground
  zones plus a 25 m grid over Mensix (15,665 points), live binary against the new one. Identical everywhere except:
  - **Hutta's outer border (88 points, 34 to 82 m higher):** Hutta's "Mountains" layer has 5 rectangle boundaries of
    version 0004 along the map edge. Our current server cannot read that version and drops them, so live has no border
    mountains on the server while the client (which reads 0004) draws them. The port makes the server match the
    client. A live defect today, only at the map edge.
  - One Hoth point by 3 mm, which also changed between two runs of the same build (a spawned object), so noise.
- NGE Mustafar: the NGE `terrain/mustafar.trn` (patch_41) mounted as a sandbox-only top archive above the live layer
  chain. It loads with no terrain errors. Its ground is almost the same as our 0014 file: 1 of 961 planet points
  differs (0.6 m) and 8 of 289 Mensix/town points (0.8 to 2.6 m, all just west of the travel point,
  -2575..-2525 x 1625..1650; roads or NGE rocks). Its legacy-map flag is off, so the server places Mustafar's rocks
  from the NGE packed maps (NGE Kashyyyk main and Tatooine keep the flag on: old random placement).
- Game tests on that test server, NGE Mustafar mounted: smoke 2/2, mustafar 6/6, mustafar-pad 4/4,
  mustafar-travel 9/9 (shuttle round trip), nge-heights 2/2, kashyyyk-canopy 9/9, kashyyyk-main 6/6, hutta-arrive
  10/10. (mustafar.json first failed: it still teleported to the old travel point; fixed in DevKit.)

**What this means for going live:**
- The server binary alone is safe for the planets we run (heights unchanged except Hutta's border, which becomes
  correct). It changes nothing visible until NGE terrain files are mounted.
- Mounting an NGE `.trn` must wait for the client: NGE Mustafar's rocks (packed maps) and roads would be solid on
  the server and missing or elsewhere in a 0014 client. Server heights for Codex's match test:
  `DevKit/state/nge-terrain/mustafar-server-heights.csv`.
- Not tested: lava/water effects on players (ribbon water type 1), NPC pathing over NGE terrain (whether the test
  server rebuilt any navmesh was not checked), NGE Kashyyyk main and Tatooine on the server, the Kashyyyk sub-zones.

## Server fixes after the client comparison (Claude, 2026-12-16 16:20-17:00). Not live

Codex compared the server heights with the 0.11.5 client at the same 1,250 points and handed back two server bugs
(ISSUES SWG-121, SWG-123). Both are in the patch now (40 files):
- **Fall-through floor faces (SWG-121):** the Mensix 222.4 m "deck" faces in the facility's r0 floor carry the
  fall-through flag; the client drops through them. The live server (4f072cdb2e) stands players on them. The server
  now skips fall-through triangles. At (-2520, 1598) the server floor goes from 222.4 to 174.5 (the ground under
  them), as in the client. The walkable platform at 230 m keeps its height.
- **Long roads (SWG-123):** Core3 ignored any point more than 500 m from a road's first control point, so the far
  end of a long road never shaped the ground on the server. It now checks a box around all of the road's segments.
  Mustafar (-6000, 1500): server 181.27 -> 180.24, client 180.16 (7.5 cm left, from Core3's nearest-height road
  sampling).

Results on the fixed build (test server ngeterr, recreated from the live backup):
- Unit tests 22/22.
- Current planets against live (15,665 points): Hutta's border as before; the 6 Mensix fall-through points;
  Mustafar (-6000, 1500) -1.04 m; Yavin 4 (5000, 5500) -0.55 m (a long road end, not yet checked against the
  client); 2 Tatooine points under 5 mm; Hoth points that change between runs of one build (spawns).
- NGE Mustafar against Codex's client ground: 1,237/1,250 within 1 cm. The other 13: 6 walkable facility floors and
  6 rock tops (objects the server counts and the client ground column does not) and the road point above.
- Game tests: smoke 2/2, mustafar 6/6, mustafar-pad 4/4 (now expects the drop-through at the old deck), mustafar-travel
  9/9, nge-heights 2/2, kashyyyk-canopy 9/9, kashyyyk-main 6/6, hutta-arrive 10/10.

Still not tested: walking into NGE rocks and their clearing around buildings, tilted snapshot rocks (Core3 turns
collision meshes by yaw only), lava/water on players, NPC pathing on 0015, NGE Kashyyyk/Tatooine on the server, and
the owner's shuttle trip in the real client against this build.

## Live (2026-12-16 17:10)

Owner: "yes install the whole port, i'm logged out". SWGEmu-Solo 0d8e517a41 built and started on live after backup
20261216-170033-pre-nge-terrain. Live tests: smoke, mustafar, mustafar-pad, mustafar-travel, nge-heights,
kashyyyk-canopy, kashyyyk-main, hutta-arrive all pass. Planets are still the 0014 files: no NGE terrain is mounted.
Next for NGE Mustafar: a paired run with the real client on test server ngeterr, then mounting the .trn on both sides.
