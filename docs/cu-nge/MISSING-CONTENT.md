# CU/NGE content we don't have yet: items, houses, vehicles

Claude, 2026-12-07. Goal 7 (CU/NGE assets). Static scan only: nothing installed, nothing tested in game.

## How this was measured

- **What NGE had:** every object template named in the final NGE client's file index
  (`Reference Library/client-data/NGE Client 0.0.203.189 Dec 15th 2011/sku0-3_client.toc`, Dec 2011):
  208,467 files, 29,069 object templates (base templates skipped).
- **What we have:** the TREs our client loads (`StarWarsGalaxies/swgemu.cfg`, including the Solo house and economy TREs),
  plus the server's Lua templates (`MMOCoreORB/bin/scripts/object` and `custom_scripts/object`).
- **Where we could get it:**
  - the MTG library TREs (`SWGSPProject/tre/mtg_*.tre`)
  - the full **SWG Source v3.0 NGE client**, already downloaded and extracted by Codex at
    `Documents/New project/asset-reference/SWGSource-Client-v3.0/extracted/`.
- For each missing item the DevKit dependency tracer followed every file it needs (mesh, skeleton, shaders, textures,
  animations) to see whether the full set exists.
- Full per-template results: [nge-object-gap.csv](nge-object-gap.csv). Columns: category, template, in our client,
  in MTG, server Lua, SWG Source asset status. Scripts: [scan/](scan/).

Everything our client has also has server Lua, so the two are in step. The gap is content the client doesn't
have yet: **14,030 of 29,069 NGE object templates** (many are quest props, NPCs and collection pieces).

## The big finding: MTG is not enough, SWG Source is

MTG has the templates for nearly everything below but often **not the models**. Of 57 missing vehicles, MTG has
the full model set for 1 (the BARC speeder). Every other vehicle is missing its `.sat` model in MTG.

The SWG Source client has them. Traced against it, **1,959 of 1,974** missing items in the families below have a
complete file set.

What stood in the way of using it:

1. **DevKit couldn't read it** (fixed 2026-12-07). 137 of its 208 archives are TRE version 6000 with an empty
   header; their file tables live in the separate `sku*_client.toc` files. DevKit now reads them through the TOCs
   and has SWG Source as a library source behind MTG (`swgsource/<file>.tre`; see `DevKit/README.md`).
2. **A few newer formats.**
   - Object templates are NGE versions; `swg tre finish` already converts STOT/SHOT 0010 to 0009.
   - **LOD files are `DTLA 0008`**, but our client only has 0005-0007. This affects 234 files, mostly buildings
     (barn, diner) and some furniture. `swg tre finish` now relabels them to 0007, which has the same layout
     ([evidence](DTLA-0008.md)).
   - Meshes (SKMG 0004), skeletons, appearances (SMAT 0003) and animations (CKAT 0001) match what our client
     already uses.

## Houses: mostly done

All 27 CU/NGE player houses are already in. They are custom "idhouses" sold by the structure deed vendor for
500,000 each: AT-AT, YT-1300, Sandcrawler, Jabba's sail barge, hangar, Jedi/Sith meditation, Emperor's spire,
Rebel spire, relaxation pool, Bespin, Yoda, commando/VIP bunkers, vehicle garage, tree house, Mustafar,
Nightsister/Singing Mountain huts and the windowed generic, Naboo and Tatooine houses.

Still missing (assets complete in SWG Source):

| Structure | Notes |
|---|---|
| Barn, Diner (`*_no_planet_restriction`) | NGE reward structures; LODs are DTLA 0008 |
| Imperial/Rebel city fountain and statue | City decorations; the `.apt` files aren't in MTG |
| Imperial/Rebel city garden (+ 2 city garden deeds) | City decorations |
| PGC merchant tent | Chronicles reward tent; the `.pob` isn't in MTG |

The NGE deed identities for the houses we already have (19, e.g. `tree_house_01_deed`) don't matter: our
custom deeds cover them.

## Vehicles: the biggest gap

> **Out of date (note 2026-12-13, Claude):** this section is the 12-07 scan. Since then the vehicles, pets,
> mounts, armor, weapons, wearables, decor, TCG and camp/harvester deed batches went live (GOALS.md goal 7). For what
> is really missing, read the **Re-scan 2026-12-12** section below.

We have 6 vehicles: speeder bike, swoop, Flash speeder, X-31, X-34, AV-21, plus the jetpack (the XP-38 has a
mobile template but no control device). NGE had about 57 vehicle mobiles. Missing, grouped:

| Group | Vehicles |
|---|---|
| Speeders (single rider) | BARC (+ Imperial/Rebel), light-bending BARC, STAP (+ gift), AB-1, V-35, USV-5 (+ s02), XP-38, Tantive IV speeder (+ adv), Organa speeder, Flare-S swoop (+ crafted), Hoverlifter (+ crafted), Air-2 swoop, Koro-2 (Zam's), Geonosian, Sith speeder, RIC-920, XJ-6 air speeder, swamp speeder, A1 deluxe floater |
| Podracers | Anakin's, Gasgano (+ light-bending), Mawhonic, Balta, IPG longtail, FG-8T8 |
| Walkers | AT-ST, Hoth AT-ST, AT-RT (camo/regular), AT-XT, AT-PT (TCG) |
| Novelty | Hover chair (Yoda), Mechno chair, Senate pod, single-pod airspeeder, Grievous wheel bike, Basilisk war droid, Mustafar panning droid, HK-47 and Merr-Sonn jetpacks |
| Multi-passenger | Desert skiff, lava skiff, snowspeeder, military transport, Republic gunship |

Related: 19 vehicle deeds and 11 vehicle schematics (crafted Flare-S, Hoverlifter, AB-1, desert skiff, USV-5, ...).

Incomplete even in SWG Source: Anakin's podracer, light-bending Gasgano and USV-5 s02 (skeleton missing); STAP
(shader); AT-RT regular (model).

What each vehicle needs on our side:

- server Lua: mobile, control device and deed
- a way to get it: vendor, crafting or loot
- for the skiffs, gunship and transport: **passenger seats, which Core3 has no code for**, and the pre-CU client exe has none either (checked 2026-12-07: no `rider1`/`passenger_N` names; NGE's seat slots carry no hardpoint). Flurry's seat-creature workaround is the plan (see GOALS.md, goal 7). Codex's research found
  Flurry's C++ for this; see `VEHICLE-HOUSING-CASE-STUDIES.md`.

Codex already wrote a BARC pilot spec (`research/BARC-PORT-SPEC.md`).

## Items

> **Out of date (note 2026-12-13, Claude):** this section is the 12-07 scan. Since then the vehicles, pets,
> mounts, armor, weapons, wearables, decor, TCG and camp/harvester deed batches went live (GOALS.md goal 7). For what
> is really missing, read the **Re-scan 2026-12-12** section below.

All counts are missing items whose assets are complete in SWG Source.

| Family | Missing | Highlights |
|---|---:|---|
| Armor | 368 | Clone trooper, deathtrooper, scout/snow/storm/assault trooper, Rebel assault/battle/spec-force/snow, galactic marine, infiltrator, Mandalorian Imperial/Rebel, bounty hunter, Ithorian defender, Kashyyykian sets, chitin, tantel |
| Weapons | 336 | 56 pistols, 51 rifles, 39 carbines, swords/2H/polearms, NGE crafted lightsabers (22), heavy weapons, ep3 weapons. 5 grenades point at a missing dev placeholder mesh |
| Wearables | 210 | 66 necklaces, 31+ cybernetic limbs, 23 backpacks, jackets, robes, hats, belts, bracelets |
| Furniture/decor | 479 + 23 paintings | `furniture/all` 114, decorative 103, house cleanup 53, Tatooine, ep3 rewards, Nym/WoD themepark rewards, Life Day, GCW, Jedi, terminals |
| TCG rewards | 379 | Series 1-8, including 57 garage display vehicles and 42 hangar display ships |
| Pet/droid deeds | 19 | Droideka, MagnaGuard, battle droid, super battle droid, dwarf spider droid, 8D8, ASN-121, pit droid, mining droid and more (not in MTG at all); plus bolotaur, varactyl, Kashyyyk bantha mounts |
| Other deeds | 15 | 6 NGE camp kits, 5 elite harvesters, geothermal generator, 3 minefields |
| Schematics | 1,780 | Mostly NGE armor (451) and weapon appearance (279) schematics |

Larger families outside this pass's scope, with counts in the CSV:

- collections (544 + 434 loot pieces)
- quest items (457)
- beast-master items
- ships (442 templates)
- NPCs/creatures (2,652)

## What "missing" does and doesn't mean

- A template in the NGE list is not a finished feature. NGE stats don't fit pre-CU combat and crafting, so each
  item still needs pre-CU stats, a source (loot, vendor, crafting) and an in-game check.
- The TOC lists everything the client shipped, including unused test objects. Some rows are dev leftovers.
- Codex's earlier family-level list (`research/CU-NGE-GAP-LIST.md`) covers systems: heroics, collections, Beast
  Master and others. This file covers the item level only.
- Already prepared but not installed: deathtrooper armor (finished by `swg tre finish`, 10 female `.sat` files
  were missing from MTG; SWG Source may have them).

## Suggested order

> **Out of date (note 2026-12-13, Claude):** this section is the 12-07 scan. Since then the vehicles, pets,
> mounts, armor, weapons, wearables, decor, TCG and camp/harvester deed batches went live (GOALS.md goal 7). For what
> is really missing, read the **Re-scan 2026-12-12** section below.

1. ~~Teach DevKit to read SWG Source~~ done 2026-12-07: `harvest`, `deps`, `find --view library` use it.
2. ~~DTLA 0008 down-conversion in `finish`~~ done 2026-12-07: a relabel to 0007 ([evidence](DTLA-0008.md)); in-game check comes with the first pilot.
3. Pilot: one single-rider vehicle end to end (BARC per Codex's spec): installed 2026-12-07 (`DevKit/mods/barc_speeder`); `vehicles/barc-pilot` passes, riding included. The first in-game look showed only a shadow: vehicles need rows in `datatables/mount/*` and relative LOD meshes, which harvest now follows (fixed the same day). Every other vehicle harvest gets this automatically, including the NGE rider pose. Owner verified the BARC in game the same day. Then the rest of the single-rider speeders in a batch: 14 built and installed 2026-12-07 as `DevKit/mods/nge_speeders` (list and exclusions in its README). Batch 2, the 16 deeded vehicles left (skiffs, walkers, podracers, chairs, droids, snowspeeder, ...), built and installed 2026-12-07 as `DevKit/mods/nge_vehicles`. Batch 3 needs deeds made.
4. Armor/weapons/wearables in themed batches with pre-CU stats (owner picks which sets).
5. Furniture/decor and TCG rewards onto the decor/veteran vendors.
6. Separate design work: passenger vehicles (C++), droid pets as companions, the faction city decorations.

## TCG structures, vehicles and mounts: what is still missing (Claude, 2026-12-12 15:45)

Checked every TCG row of `nge-object-gap.csv` against the live server's templates: 448 TCG templates, 94 without
server Lua. Most of those 94 are TCG *deed wrappers* for things the server already has under another name.

- **Already rideable:** Mechno chair, Sith, swamp, Koro-2, Geonosian, Air-2, XJ-6 and Organa speeders, senate pod,
  Balta/FG-8T8/IPG longtail podracers, TCG 8 air speeder, HK-47 and JT-12 jetpacks, armored bantha, peko peko, gualaar.
- **Houses already there as `post14_houses`**, on the structure deed vendor's Special Houses tab (500,000) and as loot schematics: AT-AT,
  hangar, Bespin, Yoda, commando bunker, Emperor's spire, Rebel spire, relaxation pool, vehicle garage, VIP bunker,
  Jedi and Sith meditation rooms; barn and diner are in `nge_structures`.
- **Really missing:** 3 TCG mounts (armored tauntaun, armored varactyl, riding tauntaun: NGE has only the creature
  models), the single-pod airspeeder, the TCG target dummy and acklay target creature (NGE practice targets; would
  need new pre-CU behavior), and the Gasgano and Mawhonic podracers (NGE has only their TCG deeds, no vehicle).
- TCG house capacity items, armor kits, title grant, in-home rain storm and the graffiti/claw multi-item sets belong to
  the other open groups (house capacity, armor kits, odd items).

## Re-scan 2026-12-12 17:00 (Claude, owner: "Yes, re-run the scan")

Same method as above (`scan/cu_gap.py` against the client's TREs, priority 60 at the top), plus an asset trace of
the still-missing decor, house, deed and wearable templates against DevKit's library view (MTG + SWG Source,
`scan/trace_1212.py`). Per template: [nge-object-gap-1212.csv](nge-object-gap-1212.csv) (new column `assets_1212`).
"Missing" means the NGE path is not in our client; several items exist here under our own paths (see below).

| Family | NGE | Missing 12-07 | Added since | Missing now | Notes |
|---|---:|---:|---:|---:|---|
| Armor | 554 | 368 | 355 | 13 | all base templates or test pieces |
| Weapons | 659 | 336 | 311 | 25 | NPC droid/turret/creature weapons; 5 grenades on a missing dev mesh |
| Wearables | 743 | 210 | 162 | 48 | 47 cybernetic limbs (assets complete), 1 Wookiee necklace (mesh missing) |
| TCG | 379 | 379 | 330 | 49 | mostly deeds for things we sell under our own deeds; target dummies, vaporator, painting, armor kits, podracers |
| Vehicles + deeds | 161 | 132 | 106 | 26 | most exist under our names (Flare-S, hoverlifter, STAP, RIC-920, snowspeeder); 2 ITV deeds (royal ship, snowspeeder) |
| Pet/droid + other deeds | 287 | 37 | 33 | 4 | bolotaur, Kashyyyk bantha, varactyl mounts exist under our names; tutorial droid |
| Houses + house deeds | 313 | 66 | 11 | 55 | see below |
| Furniture/decor/loot | 2,230 | 1,662 | 519 | 1,143 | 1,096 with complete assets: 643 collection pieces, 101 beast items, 94 Kashyyyk loot, 70 creature parts, 25 entertainer consoles, 18 skill-mod items, 15 Mustafar items, 130 others |
| Ships, components | 2,938 | 754 | 182 | 572 | JTL (Codex's lane); not traced |
| NPCs, schematics, other | 20,805 | 10,086 | 651 | 9,435 | not traced (quest props, NPCs, schematics, misc tangibles) |
| **Total** | **29,069** | **14,030** | **2,660** | **11,370** | |

Every template in the client has a server template (the scan's own "no server Lua" count missed mod folders).

**Houses: none really missing** (checked 2026-12-12 17:15 by building layout, owner: "ok check the houses"). Every
missing NGE house path uses a `.pob` layout that a client building already uses under our own name, and each is sold:
sail barge = `jabbas_house`, Jedi/Sith meditation rooms = `jedi_house`/`sith_house`, relaxation pool =
`relaxation_house`, Mustafar large = `musty_house`, Nightsister/Singing Mountain huts = `ns_hut`/`sm_hut` (all on the
structure deed vendor; the first five also as loot schematics); the generic windowed, TCG spires, bunkers, AT-AT,
hangar, garage, Bespin, Yoda, sandcrawler, tree house and YT-1300 houses likewise. The Imperial and Rebel city
gardens are `garden_{imperial,rebel}_01` from `nge_structures`, on the vendor's City Structures tab. The NGE `_01`
hut deeds and city garden deeds are alternate deed paths for the same buildings.

**Cybernetics**: NGE's slot list has `cybernetic_hand_l`, ours has no cybernetic slots that I found (I searched five
guessed names; only that one matched in NGE's list, so the full NGE slot names still need listing). Wearing them would
mean adding slots to the client's slot definitions and the player slot descriptor: untested, may hit a fixed limit
in the client program.

## Review 2026-12-12 18:30: entertainer consoles, skill-mod items, Mustafar items (Claude)

Owner: "Yes, look at them". 58 items, all with complete client assets in the SWG Source library. MTG has empty server
templates for them, no behavior. Recommendations are Claude's **(suggested)**.

**Entertainer consoles (25, `item/entertainer_console`).** NGE's stage set:

| Item | Count | What it is | Fit |
|---|---|---|---|
| Holographic backdrop (`stage_generated_backdrop_01`-`10`) | 10 | furniture, storyteller backdrop art | Decor as is. |
| Wide backdrop (`_wide_01`-`10`) | 10 | furniture, wide versions of the same | Decor; needs names (no strings in NGE). |
| Stage controller | 1 | desk that triggers the machines in the room | Needs a new system. |
| Fog, smoke and pyrotechnic machines; backdrop generator | 4 | generic equipment models | Needs a new system. |

- In NGE, the controller triggered the machines' effects and the generator made backdrops. The machines use generic
  equipment models. Fog and smoke particle files exist (`appearance/pt_fog*.prt`, `pt_smoke*.prt`), but nothing
  names which effect each machine played. Only one stage effect file exists (`clienteffect/stage_controller_explosion_1.cef`).
- **Suggested:** the 20 backdrops as decor on the decor vendor (small). The controller and machines wait for a
  "stage effects" design: a radial on the controller that plays fog, smoke or a pyro burst at the machines in the
  same room (C++ menu component, like the capacity items).

**Skill-mod items (18, `item/skillmod`).** These are NGE's alternate house signs, from events and TCG:

- Event signs, hanging and standing: Empire Day 2009, Remembrance Day 2009, Halloween, PGC, EFOL.
- Singing Mountain clan banners and signs.
- TCG sets 3 and 5.

Using one in NGE unlocked that sign for your house, so the item itself has no stats despite the folder name. NGE
has a real sign object for each (`object/tangible/sign/player/*`: `efol_hanging_sign_01`,
`imperial_empire_day_2009_sign_hanging`, `wod_sm_banner_sign_01`, ...; 15 sign templates).

Core3 makes a house's sign when the house is placed (`BuildingObject` `signObject`). *Correction (12-12):* it can
change it later too: `BuildingObject::changeSign`, used by the structure terminal's Change Sign list and now by
`nge_house_signs`.

- **Suggested:** a "house sign" item that, used inside a house you own, swaps that house's sign for the item's sign
  (C++ menu component and a core3 rebuild, the capacity items' pattern). The TCG house signs already live as decor
  (`nge_tcg` series 3 and 5) could use the same component.
- Owner's call: whether the item is used up, whether the old sign can be restored, and how it is sold or dropped.

**Mustafar items (15, `item/som`):**

| Kind | Items | Fit |
|---|---|---|
| Trophies and decor | blistmok skin rug, bleached jundak skull, massive xandank jaw, ivory tulrus tusk, blistmok heart, kubaza beetle beads, mining communication console, vat of bleach, Mustafarian reward hologram, jundak medical hologram | Decor. The trophies would make rare drops from the matching Mustafar creatures; the console, vat and holograms suit the decor vendor or the Mustafar NPCs. |
| Quest items | droid factory records, lava flea bounty document, planetary map, plate of tanray meat, Sher Kar syringe (poison gas immunity) | Only meaningful with the Mustafar quests. Leave for the quest work. |

Next steps, smallest first (all **suggested**):

1. ~~Mustafar trophies as rare drops, plus the console, vat and holograms on the decor vendor.~~ Live 2026-12-12 19:05 (`DevKit/mods/nge_som_decor`).
2. ~~The 20 backdrops on the decor vendor.~~ Live 2026-12-12 19:05 (same mod).
3. ~~House sign swapping (C++).~~ Live 2026-12-12 19:05 (`DevKit/mods/nge_house_signs`); the sign items have no vendor or drop yet.
4. Stage effects (C++, design first): built 2026-12-12 as `DevKit/mods/nge_stage` (sandbox 24/24), not installed.

## Cybernetics: first server test (2026-12-12 20:12, Claude)

Codex's client review: `ClientBuild/Cybernetics-client-review-2026-12-12.md`. Server side of its first test, run in a
sandbox (`DevKit/scenarios/cyber/cyborg-arm.json`, every find matched; equip is `transferItemArmor` to the player,
taking off is `transferItemMisc` to the inventory):

- The pre-CU right and left cyborg arms (`object/tangible/wearables/cyborg/arm_*_s01.iff`) equip and come off.
- An arm and a right bracer are worn together (bicep_r vs bracer slots).
- An arm put on over a long-sleeve jacket (both use bicep_r) is kept and the jacket comes off.
- Not checked: how the arm looks (needs the real client: does it replace the bare arm, how sleeves look), relog,
  other species, the forearm and hand pieces (Codex: the hand slot is missing from both slot tables).

## Tusken collection pieces (2026-12-12 21:55, Claude)

Owner: "go ahead and do 1 and 2". The pre-CU client has no collection system (no `datatables/collection`, no
collection window) and Core3 has none, so NGE collections can't work as collections here. NGE's Tusken pieces became
plain rare drops: `DevKit/mods/nge_tusken_relics` (11 relics at 3% on every Tusken, the Tusken King's rifle as a 25%
trophy). Built, sandbox 18/18, not installed. NGE collection items use object type 8235, which Core3 doesn't know:
any later collection batch needs gameObjectType 8211 in its server templates.

## Collection pieces, batch 1 (2026-12-13 06:50, Claude)

Owner: "yes start on the collection pieces". `DevKit/mods/nge_collections1`: 102 pieces as rare drops (GCW statuettes
from Imperial/Rebel NPCs 1%, Force relics from Dark Jedi and dark side NPCs 5%, treasure from syndicate NPCs 2%). Built,
sandbox 114/114, not installed. The drop rolls come from `custom_scripts/mobile/solo_extra_rolls.lua`, a load-time
wrapper that adds rolls by faction, template name, level or "humanoid" (one rule file per mod), so mobile files stay
stock. Batch 2 (`nge_collections2`, 12-13 06:55): the 148 rare-weapon trophies from humanoid NPCs level 30+ (0.5-2%),
sandbox 151/151, not installed. Batch 3 (`nge_collections3`, 07:05): the 34 Aurebesh tiles and 2 new hanging lamps on
the decor vendor, sandbox 36/36, not installed; NGE's collection plants, flowers, stones and other lamps use stock
models, so they were left out. Was next: Aurebesh tiles; decor sets (plants, flowers, hanging lights, stones). Assembled sets (Meatlump, IG-88,
deathtrooper research) and rare fish need more thought.

## Review 2026-12-13 07:25: leftover loot, armor display pieces, Beast Master items (Claude)

Owner: "Go ahead and start on 1-3 now".

- **Kashyyyk loot (94) and creature parts (70):** the 12-12 re-scan predates `nge_creature_loot` (live 12-12):
  all 94 Kashyyyk pieces and 21 creature parts are in. Of the other 49: 27 are NGE heroic-instance junk (Echo Base
  AT-AT/snowspeeder/wampa/tauntaun, Exar Kun, Star Destroyer) with no source here (our Hoth has no wampas), 14 are
  creature parts with no name in NGE, 6 are named parts (humanoid skull, two arm bones, lizard scale, mantis arm, a
  horn named "Hide") not yet given a source, plus Mara Jade's com-number and Wedge's autograph. Nothing built.
- **GCW armor display pieces (57):** each uses a worn armor model already in our client (stormtrooper, scout, shock,
  Rebel assault/battle, marine). Left out. **Deathtrooper outbreak pieces (60):** stock props under story names;
  no deathtrooper NPCs here. Left out (a future deathtrooper event could drop them). **Trader collections:** the
  assembled Posed IG-88 and Posed Stormtrooper statues have new models: on the decor vendor in `nge_collections4`;
  their 14 loose parts left out. The IG-88 "prototype" pieces point at a placeholder model.
- **Beast Master items:** 145 "converted pet" decorations (a still creature to place in a house; 129 models in
  our client, 16 need SWG Source models) plus the DNA storage device, beast dye and incubated egg (tied to NGE's
  Beast Master profession; left out). Pilot: 5 figures (bantha, dewback, kaadu, rancor, varactyl) on the decor
  vendor in `nge_collections4`, so the owner can see how a creature model looks placed still before the rest.

`nge_collections4`: built, sandbox 7/7 (all four collection batches together, 308 checks), not installed.

## Re-scan 2026-12-15 16:30 (Claude, owner: "refresh the missing-content report")

Script [scan/gap_1215.py](scan/gap_1215.py), per template [nge-object-gap-1215.csv](nge-object-gap-1215.csv) (columns
`status_1215`, `live_in`). It re-checks the **11,370 NGE templates missing on 12-12** against today's live client chain
(the 9 condensed `solo_*` layers). **1,599 are live now; 9,771 are still missing.**

| category | live since 12-12 | still missing | of those, full asset set traced |
|---|---:|---:|---:|
| furniture / decor | 692 | 451 | 450 |
| other tangible (collections, loot, props) | 812 | 3,001 | (not traced) |
| creatures / NPCs | 93 | 2,500 | (not traced) |
| schematics | 0 | 1,780 | (not traced) |
| other (quest, static, buildings content) | 2 | 1,247 | (not traced) |
| ships / ship components | 0 | 381 / 191 | (not traced; JTL is Codex's lane) |
| houses / house deeds | 0 | 36 / 19 | 31 / 19 |
| vehicles / vehicle deeds | 0 | 19 / 7 | (not traced) / 7 |
| wearables | 0 | 48 | 47 (all cybernetics) |
| TCG | 0 | 49 | (not traced) |
| weapons / armour | 0 | 25 / 13 | (creature and droid weapons, armour base templates: not player items) |

"Full asset set traced" comes from the 12-12 trace, which only covered some families: elsewhere it is unknown, not
missing. Most of what is left is not player content: schematics, quest items, static world props, ship parts, NPC
bodies, food and components that need NGE's crafting and quest systems.

**What is left that a player would see, and could be built with the existing pattern:**
1. **Creature-loot collection pieces: 309** (`object/tangible/loot/creature_loot/collections` 260 + `generic` 49, e.g.
   bondar crystals and shards), every asset present. NGE's collection drops from creatures; here they would be
   loot drops plus decor, like nge_collections1/2.
2. **Houses: 36 + 19 deeds** (31 and 19 with full assets): AT-AT house, hangar, Jabba's sail barge, Jedi and Sith
   meditation rooms, TCG Emperor's and Rebel spires, relaxation pool, windowed generic houses, city gardens.
3. **Vehicles: 19 + 7 deeds** (assets not traced): crafted Flare-S swoop and hoverlifter, XP-38, STAP, pod racer,
   TCG air speeders, a walker, plus two "instant travel terminal" deeds.
4. **Cybernetics: 47**, every asset present, left out on 12-07 on purpose (no cybernetics in pre-CU; the server test of
   12-12 above found the hand slot missing). Needs a design decision first.
5. **Loot schematics: 30**, every asset present; they unlock NGE schematics, so each needs a pre-CU equivalent.
6. Small leftovers: Beast Master egg, dye and DNA storage (no Beast Master system here), costume kits, kubaza beetle
   figure (its skeleton exists nowhere).

