# CU/NGE in-client check (goal 7)

Written by Claude on 2026-12-15 for the owner's first look at what went live today. It takes about 30 minutes.
Updated 15:00-16:15 with the creature figures (2), NPC looks and Mustafar colours (3c).
Everything below passed scripted tests. This look covers what a script can't: how things look, read and feel.

Write down what you see in a reply, or in `OVERNIGHT-NOTES.md`. "fine" is enough. For problems, note the name and what looked wrong.

Commands assume your GM character. Teleport is `/teleport <x> <y> <planet>`.

## 1. Hairstyles (about 8 min)

**Character creation** (real launcher; uses one character slot, 10 per account):
- [x] Human female: the hair list should now hold 71 styles instead of 39. Does the screen cope (scrolling, icons)?
      Pick one from near the end. **Owner 2026-12-16: "the female hair looked right".**
- [ ] Rodian or Zabrak: new styles at the end of the list. Does the hair sit right on the head?
- [ ] Wookiee or Sullustan: these bodies never had a hair choice at creation before. Does a picker appear? Sullustan
      also has beards.
- [x] Hair colour: change it on the creation screen and check the colour takes. **Owner 2026-12-16: took.** (New
      character on the nate account; GM via account level 15 at creation, /teleport works.)

**Image Designer** (on your GM character; hair skill 12 needs these boxes in order):
```
/target yourself, then one per line:
/grantSkill social_entertainer_novice
/grantSkill social_entertainer_hairstyle_01
/grantSkill social_entertainer_hairstyle_02
/grantSkill social_entertainer_hairstyle_03
/grantSkill social_entertainer_hairstyle_04
/grantSkill social_imagedesigner_novice
/grantSkill social_imagedesigner_hairstyle_01
/grantSkill social_imagedesigner_hairstyle_02
/grantSkill social_imagedesigner_hairstyle_03
/grantSkill social_imagedesigner_hairstyle_04
/imagedesign   (on yourself)
```
- [x] The hair tab lists the new styles. Pick one and accept: it changes, and the colour can be set.
- [x] Nothing in the Image Designer window looks broken. **Owner 2026-12-16: "image designer works, new styles show".**

## 2. Decor vendor (about 5 min)

The vendor stands at Mos Eisley's jawa market: `/teleport 3502 -4948 tatooine`. New categories:
- [ ] **NGE Statues and Creature Figures**: the 5 pilot Beast Master figures (bantha, dewback, kaadu, rancor, varactyl).
- [ ] **NGE Creature Figures A-K** and **L-Z** (live 15:03): the other 139. Buy three or four (try a big one, e.g. a
      rancor-sized one, a flyer and a small one) and place them. Right size, pose and colour? Facing sensibly?
      The monkey lizard's name was missing in NGE too; I added one.
- [ ] **NGE Veteran Rewards**, **NGE Empire Day and Remembrance Day**, **NGE Life Day and Love Day**: browse;
      place one or two pieces.
- [ ] **NGE Storyteller: Hoth Base / Droids, Tech and Wrecks / Statues and Fountains / Ruins, Relics and Wilds /
      Town and Camp**: browse; place one.
- [ ] **NGE Aurebesh Tiles and Lamps**: a tile and a hanging lamp.
- Names, icons and prices OK? Anything that looks wrong once placed (floating, invisible, untextured)?
  **Owner 2026-12-16: decor looks right.** Stage: fog machine did nothing, no options (SWG-110).
- [ ] **NGE Stage Equipment** (live 13:53): place a Stage Controller and a fog, smoke and pyro machine in one room of
      your house; use the controller's radial (fog, smoke, pyro, backdrop, stop all). Do the effects look right?

## 3. New planets: creatures and NPCs (about 5 min)

Spawns are random, so look around each stop for a minute (fly or run a little):
- [ ] **Hoth** `/teleport -3000 3000 hoth`, then `3000 -3000 hoth`: wampas, cracktooth narglatches, probe droids,
      snowtrooper patrols (white armour), an Imperial scouting party, Rebel patrols (troopers now in NGE's Echo Base looks, see 3c).
- [ ] **Nal Hutta** `/teleport -3000 3000 hutta`, then `3000 -2500 hutta`: whuffa worms, painted spats, finned
      blaggarts, razor anglers, kliknik, bane-back spiders, quenkers; bosses angler king/queen and mutant acklay are rare.
- [ ] **Chandrila** `/teleport -3000 3000 chandrila`, then `2500 -3000 chandrila`: murra, hawk bats, spiketail
      blurrgs, Black Sun gangs (runner, smuggler, enforcer).
- Look and names OK? Snowtroopers and Rebels wearing their armour? Anything T-posing, invisible or oddly sized?

## 3b. Colours on NGE armour and clothes (about 2 min)

Since 13:17 the NGE armour, clothing, pets, ships and decor carry their colour data (they had none before).
- [ ] Create an NGE armour piece and a garment and wear them:
      `/object createitem object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_chest_plate.iff`
      `/object createitem object/tangible/wearables/jacket/jacket_s48.iff`
      (Changed 12-16: the first picks could not be worn by the owner. The assault trooper plate needs the Imperial
      faction and the padawan robe needs Jedi rank `force_title_jedi_rank_02`, as in NGE; 33 of the 39 NGE chest
      plates have a faction or certification requirement.)
      Do the colours look right (not flat grey/default)?
- [ ] If you can, dye or craft one with a colour choice: does the colour take?
- [ ] On a heavier or more muscular character, does the clothing follow the body shape?

## 3c. NGE NPC looks and Mustafar colours (about 5 min, live 15:44)

Spawn them next to you, look, then target each and `/kill` (corpses decay in about 2 minutes). Somewhere quiet:
`/teleport -3200 -3200 tatooine`.
- [ ] `/createCreature hoth_rebel_trooper` (3 or 4 times; the look is random): NGE's Echo Base snow soldiers, men and
      women. Before today they were a plain body in snow armour.
- [ ] `/createCreature hutta_evocii_refugee` (3 times): ragged refugee clothes (NGE's Myyydril refugees).
- [ ] `/createCreature hutta_pirate` (4 or 5 times): 3 of its 10 looks are new (deckhand, first mate, plunderer).
      **The pirates attack**: `/kill` them first.
- [ ] Mustafar variants, each next to its base creature, so the colour difference shows:
      `/teleport 0 0 mustafar`, then `/createCreature must_tulrus` and `must_tulrus_magma_drenched` (red),
      `must_lava_flea` / `must_lava_flea_smoldering` (deep red), `must_blistmok` / `must_blistmok_shrieker` (dark teal) /
      `must_blistmok_trampler` (dark orange), `must_jundak` / `must_jundak_devourer` (red),
      `must_xandank` / `must_xandank_onyx_plated` (black) / `must_xandank_patriarch` (grey). All attack: `/kill` them.
      Is each variant visibly different from its base? Do the colours look like something, or wrong/garish?

## 4. Loot (about 2 min, optional)

Drops are rare by design, so a few kills prove little. To see the items directly, GM:
```
/object createloot nge_npc_personal
/object createloot nge_heroic_tusken
```
- [ ] Names and icons readable; examine one.
- Real drops: kill humanoid NPCs level 30+ for a while (collection trophies, 0.5-2%). Tell me if nothing ever shows.

## 5. The missing "initialshadinggroup" shader (about 5 min, added 12-15)

36 stock models name a shader no source has (`shader/initialshadinggroup.sht`, an authoring leftover). Before any fix,
see what the client draws for those faces today. A fix is built but **not installed** (`DevKit/mods/fix_house_shader`):
it would turn them into grey concrete everywhere, which is wrong if they are lamp light parts.

**Lamps** (the stock crafted lamps; the lit parts are the suspect faces). GM:
```
/object createitem object/tangible/furniture/all/frn_all_light_lamp_desk_s01.iff
/object createitem object/tangible/furniture/all/frn_all_light_lamp_table_s01.iff
/object createitem object/tangible/furniture/all/frn_all_light_lamp_free_s01.iff
/object createitem object/tangible/furniture/all/frn_all_light_lamp_candlestick_free_s01.iff
```
Examine each (the 3D preview), and drop one in a house if you have one.
- [ ] Bulb / flame / shade: does any part look missing, white, pink/purple, black, or flickering?

**Houses** (most suspect: the large windowed house S01, whose close-up outside model has the stray faces, and S02, whose
inside stairs do). GM, then use the deed on open ground:
```
/object createitem object/tangible/deed/player_house_deed/generic_large_window_s01_deed.iff
/object createitem object/tangible/deed/player_house_deed/generic_large_window_s02_deed.iff
/object createitem object/tangible/deed/player_house_deed/jabbas_house_deed.iff
```
- [ ] Walk around the outside up close, then from 60-100 m (the sail barge's stray faces are on its distance models).
  Any small odd-coloured or missing patch? Note roughly where.
- [ ] In the S02 house, go inside and look at the stairs.
- Afterwards: destroy the houses (`/destroystructure` from inside, or redeed) and the lamps.

Tell me what each showed. If nothing looks wrong, the fix is not needed; if only houses do, I fix just those 6 models.

## 6. NGE cybernetics (about 5 min, live 19:53)

Weapon/armor vendor, page "NGE Cybernetics" (32 pieces), or `/object createitem object/tangible/wearables/cybernetic/<name>.iff`
(e.g. `cybernetic_crafted_s02_arm_l`, `cybernetic_crafted_s05_torso`, `cybernetic_crafted_s01_legs`,
`cybernetic_crafted_s03_forearm_r`, `cybernetic_crafted_s02_hand_l`, `cybernetic_anakin_forearm`). Take off shirt,
jacket, pants and boots first (Core3 only clears one occupied slot when equipping).

- Does each piece show on the body (not invisible, not floating)? Arms, torso and legs replace whole body parts in NGE.
- Clipping with clothes worn over them, and with the forearm and hand together.
- If you have a non-human character: models exist for human, Ithorian and Wookiee only.
- Examine one: name, no armour stats.

## 7. New vehicles (about 3 min, live 17:48, added 12-16)

Vehicle deed vendor: **Landspeeders** tab, "XP-38 Landspeeder"; **Bikes** tab, "Light-Bending Podracer" (1 credit each).
Or GM: `/object createitem object/tangible/deed/vehicle_deed/landspeeder_xp38_deed.iff` and
`.../pod_racer_light_bending_deed.iff`. Use the deed, call the vehicle, mount it.
- [x] Each one: model shows, rider sits right (not floating or inside the hull), drives and turns normally. **Owner 2026-12-16: models show, speed fine.**
- [ ] The podracer's light-bending look: does it read as a shimmer/cloak effect, or look broken?
- Known: the podracer deed's description is still the Swoop deed's text.

## 8. Mail gifts and collection fish (about 3 min, live 17:21, added 12-16)

Decor vendor (same as section 2), category **NGE Mail Gifts**: 11 pieces, 10,000 credits each.
- [ ] Browse; buy and place two or three (e.g. the Love Day heart, the key to the city, the rug). Look right once placed?

Fish (16 trophies). Fishing gives one 5% of the time, so to see them directly, GM:
```
/object createitem object/tangible/loot/creature_loot/collections/fish_naboo_gooberfish.iff
/object createitem object/tangible/loot/creature_loot/collections/fish_rare_ray.iff
/object createitem object/tangible/loot/creature_loot/collections/fish_endor_trout.iff
```
- [x] Names, icons, examine; drop one in a house: right size, not floating? **Owner 2026-12-16: fine.**
- [ ] Optional: fish for a while (`/fish` with a pole and bait). Tell me if a collection fish ever comes up.

## Back home
`/teleport 3700 -4800 tatooine`. Tell me what you found; problems become fixes.
