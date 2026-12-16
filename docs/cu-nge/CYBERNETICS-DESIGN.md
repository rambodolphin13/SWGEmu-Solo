# NGE cybernetics: design options (Claude, 2026-12-15, for the owner's call)

Owner chose option 1 (2026-12-15, "Cybernetics first"): built as `DevKit/mods/nge_cybernetics` (see its README). Earlier work: MISSING-CONTENT.md "Cybernetics: first server test" (12-12) and
`ClientBuild/Cybernetics-client-review-2026-12-12.md` (Codex).

## What there is

47 NGE pieces, all client files present in the SWG Source library (not in our client yet):

| Group | Pieces | NGE slots | In our client? |
|---|---:|---|---|
| Arms (left and right, s01-s05, plain and "crafted") | 17 | bicep, bracer upper/lower, chest3 | all slots exist |
| Torsos | 7 | chest2, chest3_l, chest3_r | all slots exist |
| Legs | 6 | chest3_l/r, pants1, pants2, shoes | all slots exist |
| Forearms (incl. Anakin's) | 9 | bracer upper/lower + `cybernetic_hand_*` | hand slot missing |
| Hands | 8 | `cybernetic_hand_*` | hand slot missing |

Models exist for human, Ithorian and Wookiee only (66 `.sat` files, male and female). Other species would see
nothing or a wrong model. The (hum/ith/wke) list is the NGE one; we have not checked how the pre-CU client draws them.

Pre-CU already has 6 cyborg pieces on our server and client (`object/tangible/wearables/cyborg/`, arm, forearm,
hand, left and right). They use `bicep`, `bracer` and `gloves`: the 12-12 sandbox test equipped the arms.

MTG gives the NGE pieces placeholder armour stats (its own comment: "default Blue Frog stats": light armour,
65 to every resist, 20 encumbrance) and no skill mods. NGE's real cybernetics (special abilities, installation by a
cybernetic engineer NPC) are not in any source we have.

## Options

1. **Cosmetic only, existing slots (smallest).** Port the 30 arms, torsos and legs as wearables with no stats, on
   the existing slots. Skip forearms and hands, or move them onto the pre-CU slots (`bracer` for forearms,
   `gloves` for hands) so no slot table changes. Sold on a vendor or as rare loot. Risk: how they look on the
   pre-CU skeleton is unknown until seen in the client.
2. **Cosmetic plus light armour.** As 1, with modest armour (like MTG) so they compete with armour pieces. Needs a
   balance call: a full cyborg set would cover chest, arms and legs.
3. **Real cybernetics.** Skill mods or abilities per piece, installed and removed by an NPC for a fee, maybe a
   credit sink for goal 5. New design and C++ work; nothing to port.

The missing `cybernetic_hand` slot is avoided in every option by using `gloves`/`bracer`. Adding a real slot means
changing the client's slot tables and the player slot descriptor (untested, may hit a client limit), so it is not
suggested.

**(suggested)** Option 1 with forearms and hands on the pre-CU slots, as one mod (`nge_cybernetics`), sandbox
equip test per group, then an in-game look before going further.
