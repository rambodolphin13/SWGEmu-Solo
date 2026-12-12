# NGE pets review, 2026-12-12

Reviewed server commit `7b48a12c4a`, DevKit `77a835a`, local shared mobile templates and Claude's recorded tests. The 08:43 deployment was already live. This was an independent source and log review. I did not change the server, install a TRE or run scenarios.

**Recommendation** — Prioritize the creature deed calculation and verify droid commands and damage before treating the vendor's combat roles as complete. The tests demonstrate that the models spawned. They do not establish how the pets perform.

## High — Uncrafted creature deeds divide by zero during validation

The vendor gives an uncrafted deed. `PetDeed.idl:80–99` initializes both damage values to 20 and attack speed to zero. `PetDeedImplementation.cpp:33–43` loads the device and mobile paths without setting speed. The crafting path at line 284 normally supplies it.

On first use, `PetControlDeviceImplementation.cpp:203,1407–1419` checks the level. `PetDeedImplementation.cpp:229` computes 20 divided by zero and converts the result to an integer. That conversion has no defined result for infinity. **Adjust Pet Level** calls the same calculation again at lines 632–642, changes the level and reloads the pet. It leaves the deed speed unchanged. The logged workaround made all three creatures appear, but it does not establish a valid level or safe calculation. No crash was established by this review.

Give uncrafted vendor deeds coherent stats including a positive speed before validation. Guard the calculation for saved deeds as well. Preserve crafted stats. Test Chuba, Lava Flea and Carrion Spat with an ordinary character, including first call, storage and recall after restart. Check the resulting level and whether the adjustment dialog recurs.

## High — Eight fighter templates likely miss attack and guard

`DevKit/mods/nge_pets/tools/pets.py:140–188` assigns DZ70 species 222 to fighter **deeds**. The generated `custom_scripts/object/nge_pets/mobile/nge_pet_droids.lua` overrides only the mobile's object type. The deed species feeds the health calculation at `DroidDeedImplementation.cpp:420`. In contrast, `CreatureObjectImplementation.cpp:4374–4380` reads the **mobile** species. Without a combat module, `DroidObjectImplementation.cpp:367–381` accepts only 216 or 222. `PetControlDeviceImplementation.cpp:1245–1250,1270–1275` uses that result to grant commands.

DevKit's IFF reader found these explicit species values in the local client mount's shared mobile files. Runtime species on the server still needs confirmation.

| Mobile species | Advertised fighters | Expected innate command eligibility |
|---|---|---|
| 210 | Droideka, B2 Super Battle Droid | No |
| 217 | IG-100 MagnaGuard, B1 Battle Droid | No |
| 219 | Dwarf Spider Droid, Union Sentry | No |
| 213 | CWW-8 | No |
| 70 | Guardian Mark II | No |
| 216 | INS-444 | Yes |
| 222 | ASN-121, Mark IV Sentry | Yes |

Verify the effective species and trained commands on a newly redeemed pet. If confirmed, assign the intended species on the dedicated server-only mobile templates. Check existing devices separately because commands are assigned when the deed creates the device. Leave the shared NPC templates untouched.

## High — Combat damage may remain at the pet defaults

The README gives heavy and light values of 112–118 and 80–90. `DroidObject.idl:97–109,512–524` initializes both damage fields to 1 and uses those fields for pets. A control device makes the droid a pet per `AiAgentImplementation.cpp:4965`. `DroidDeedImplementation.cpp:417–463` attaches it before initializing modules and applying the pet damage values via `DroidObjectImplementation.cpp:244–263`. The module initializer that sets these fields (`DroidCombatModuleDataComponent.cpp:96–108`) needs an installed module, which these vendor deeds lack.

Verify the pet's actual minimum and maximum damage after redemption and after recall. Compare a heavy fighter, a light fighter and a worker. If both combat classes retain 1–1, initialize the intended values specifically for these vendor pets without overwriting module values on crafted droids.

## Test evidence and cleanup

After Claude's reruns through 09:03:58, all 18 latest reports were from after the 08:43 restart. They contain 54 successful `find` steps, 18 `@pet/pet_menu:device_added` messages and three `@bio_engineer:pet_sui_level_fixed` messages. There were **zero explicit `expect` checks**. The earlier failed creature calls are consistent with the adjustment dialog. See `DevKit/state/tests/20261212-085303-pets_nge-pets_chuba_deed/events.jsonl` for the successful workaround.

- `DevKit/mods/nge_pets/tools/tests.py:32–59` creates deeds as a GM. It bypasses the vendor's category, charge and delivery code. Add explicit expectations for the exact purchase and device messages. Test insufficient funds, a full inventory, one debit per successful purchase and one device per consumed deed. Confirm ownership, recall and cleanup. A template match alone does not prove ownership.
- The cleanup regex includes a standalone `Deed for` alternative and a pet-name prefix. `PlayAction.cpp:539–569` uses case-insensitive substring matching and sends a destroy request for every match in the tester's inventory. This can remove unrelated deeds. The 18 reviewed reports showed zero such removals. Remove the broad pre-clean and target only the specific objects created in the run. Confirm the pet and device are gone.
- All 18 vendor entries map to scenario names. Visual appearance, following, real combat behavior and restart persistence remain unverified by these logs.
