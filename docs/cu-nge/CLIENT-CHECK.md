# CU/NGE in-client check (goal 7)

Written by Claude on 2026-12-15 for the owner's first look at what went live today. It takes about 20 minutes.
Everything below passed scripted tests. This look covers what a script can't: how things look, read and feel.

Write down what you see in a reply, or in `OVERNIGHT-NOTES.md`. "fine" is enough. For problems, note the name and what looked wrong.

Commands assume your GM character. Teleport is `/teleport <x> <y> <planet>`.

## 1. Hairstyles (about 8 min)

**Character creation** (real launcher; uses one character slot, 10 per account):
- [ ] Human female: the hair list should now hold 71 styles instead of 39. Does the screen cope (scrolling, icons)?
      Pick one from near the end.
- [ ] Rodian or Zabrak: new styles at the end of the list. Does the hair sit right on the head?
- [ ] Wookiee or Sullustan: these bodies never had a hair choice at creation before. Does a picker appear? Sullustan
      also has beards.
- [ ] Hair colour: change it on the creation screen and check the colour takes.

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
- [ ] The hair tab lists the new styles. Pick one and accept: it changes, and the colour can be set.
- [ ] Nothing in the Image Designer window looks broken.

## 2. Decor vendor (about 5 min)

The vendor stands at Mos Eisley's jawa market: `/teleport 3502 -4948 tatooine`. New categories:
- [ ] **NGE Statues and Creature Figures**: the 5 Beast Master figures (bantha, dewback, kaadu, rancor, varactyl).
      Buy one and place it in a house. **Your verdict decides the other 91.** Worth it, or not?
- [ ] **NGE Veteran Rewards**, **NGE Empire Day and Remembrance Day**, **NGE Life Day and Love Day**: browse;
      place one or two pieces.
- [ ] **NGE Storyteller: Hoth Base / Droids, Tech and Wrecks / Statues and Fountains / Ruins, Relics and Wilds /
      Town and Camp**: browse; place one.
- [ ] **NGE Aurebesh Tiles and Lamps**: a tile and a hanging lamp.
- Names, icons and prices OK? Anything that looks wrong once placed (floating, invisible, untextured)?
- [ ] **NGE Stage Equipment** (live 13:53): place a Stage Controller and a fog, smoke and pyro machine in one room of
      your house; use the controller's radial (fog, smoke, pyro, backdrop, stop all). Do the effects look right?

## 3. New planets: creatures and NPCs (about 5 min)

Spawns are random, so look around each stop for a minute (fly or run a little):
- [ ] **Hoth** `/teleport -3000 3000 hoth`, then `3000 -3000 hoth`: wampas, cracktooth narglatches, probe droids,
      snowtrooper patrols (white armour), an Imperial scouting party, Rebel patrols in snow gear.
- [ ] **Nal Hutta** `/teleport -3000 3000 hutta`, then `3000 -2500 hutta`: whuffa worms, painted spats, finned
      blaggarts, razor anglers, kliknik, bane-back spiders, quenkers; bosses angler king/queen and mutant acklay are rare.
- [ ] **Chandrila** `/teleport -3000 3000 chandrila`, then `2500 -3000 chandrila`: murra, hawk bats, spiketail
      blurrgs, Black Sun gangs (runner, smuggler, enforcer).
- Look and names OK? Snowtroopers and Rebels wearing their armour? Anything T-posing, invisible or oddly sized?

## 3b. Colours on NGE armour and clothes (about 2 min)

Since 13:17 the NGE armour, clothing, pets, ships and decor carry their colour data (they had none before).
- [ ] Create an NGE armour piece and a garment and wear them:
      `/object createitem object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_chest_plate_gcw.iff`
      `/object createitem object/tangible/wearables/robe/robe_jedi_padawan_generic.iff`
      Do the colours look right (not flat grey/default)?
- [ ] If you can, dye or craft one with a colour choice: does the colour take?
- [ ] On a heavier or more muscular character, does the clothing follow the body shape?

## 4. Loot (about 2 min, optional)

Drops are rare by design, so a few kills prove little. To see the items directly, GM:
```
/object createloot nge_npc_personal
/object createloot nge_heroic_tusken
```
- [ ] Names and icons readable; examine one.
- Real drops: kill humanoid NPCs level 30+ for a while (collection trophies, 0.5-2%). Tell me if nothing ever shows.

## Back home
`/teleport 3700 -4800 tatooine`. Tell me what you found; problems become fixes, and the Beast Master verdict decides
the next batch.
