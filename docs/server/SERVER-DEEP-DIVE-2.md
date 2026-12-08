# Server deep dive, part 2 (2026-12-08 day, Claude)

The owner went to work and asked for another dive into the server. Part 1 (last night) is `SERVER-DEEP-DIVE.md`.
This part looked at how the server behaves over a day of uptime and reviewed the Solo-only C++ (the code that is
newest and least tested) for crashes, lock-ups and runaway growth. Another session was working on UI at the same
time, so this one stayed out of client UI and Manager panel files.

## Short version

| # | Finding | Effect | Status |
|---|---|---|---|
| 1 | Companion medic/loot code locked things wrongly | under bad timing a companion (or you) could freeze for good: no more commands | fixed, live |
| 2 | Simulated bazaar buyer could race a player's instant buy | seller paid twice and the bought item destroyed (rare) | fixed, live |
| 3 | A bazaar item you bought from the simulated market was deleted after 7 days if not picked up | lost purchase, no mail | fixed, live |
| 4 | Living World performers started music/dance without locking the NPC | occasional corrupted state on busy performers | fixed, live |
| 5 | Vehicle passengers: driver and passenger getting off at the same moment | passenger teleported oddly / added to the zone twice | fixed, live |
| 6 | Two bazaar refills could overlap at startup | overshoot the listing target, shared state unlocked | fixed, live |
| 7 | Idle CPU, memory, database growth, runtime errors over a day | all healthy (numbers below) | measured |
| 8 | Smaller items for the owner | see "Left for the owner" | listed |

## How it was checked

- Three independent read-only reviews of the Solo C++ (bazaar/auction/vendor; account companions; everything else
  on the server side), each told to look for crashes, locking mistakes, growth and restart problems. Every finding
  acted on here was re-read in the code first; the engine's cross-lock (`Locker(a, b)`, engine3
  `ReadWriteLock::lock(Lockable*)`) was read to confirm the mechanism: when `b` is not held by the current thread,
  the engine unlocks and relocks `b` anyway (the `assert` that would catch it is compiled out in this build).
- Fixes built in the separate perf tree and A/B tested in the restore sandbox against last night's binary, then
  deployed with a backup (`before-lock-fixes`), then tested on live as Testkit.

## 1. Companion support task (CompanionSupportTask.h)

- `findPack` and `awardMedicalXp` did `Locker(character, pet)` while nothing was locked. Under contention (the
  owner has the companion's Behavior/Gear window open, or the task timer holds the character) the engine unlocks a
  pet lock this thread never took and leaves the pet locked when it returns: the companion's AI freezes and
  anything touching it (store, call) can hang. Now a plain `Locker(character)`.
- Looting called `PlayerManager::lootAll(owner, corpse)` with the owner unlocked; `lootAll` cross-locks the corpse
  against the player, so the same fault could hit the player (every later command hangs). Now the owner is locked
  first, the same as `/loot`.

## 2-3, 6. Simulated bazaar (AuctionManagerImplementation.cpp)

- `completeSimulatedMarketPurchase` takes the item lock, then cross-locks the manager (the engine may release the
  item lock while it waits), then marked the listing SOLD without looking again. A player's instant buy in that gap
  meant: the seller paid twice and the object the player bought deleted. It now re-checks status, owner and price
  after the manager lock.
- `expireSale` for a system listing deleted it whatever its status, without a lock. A system listing a player had
  bought (SOLD, waiting in their available items, 7-day expiry) was deleted the first time a search walked past it
  after 7 days, with no mail. Now, under the item lock: unsold listings are removed as before; a bought one gets
  another 7 days and keeps waiting for its buyer.
- `refillSimulatedBazaar` runs from the startup check, a delayed 120 s task and the hourly check; two at once would
  both count the same listings and share an unlocked static list. Only one runs at a time now.

## 4. Living World performers (LuaCreatureObject.cpp)

`startMusic`, `startDance` and `stopMusicPerformance` are called by the director from timed events with nothing
locked, and change the NPC's posture, target and entertaining session, which its AI changes under its lock. They
now lock the NPC first, like the stock bindings.

## 5. Vehicle passengers (VehiclePassengers.h, DismountCommand.h)

`/dismount` as a passenger cross-locks the seat; the driver's "everyone off" cross-locks the passenger. Either can
lose its lock for a moment while waiting, so both now check the passenger is still in that seat before getting them
off.

## Tests

- Sandbox, fixed binary vs last night's: companion heal 4/4 and harvest 8/8 (the changed paths) on both; Living World
  cantina pass on both; `vehicles/barc-pilot` 3/3 on both. `companion/behavior` "Aggressive ... joins the fight"
  fails on **both** binaries (old issue); `companion/tank` is flaky on both (fixed binary passed 5/5, old 2/5).
- Live after the deploy (07:45, Testkit): smoke 2/2, companion heal 4/4, harvest 8/8, summon 1/1,
  `jtl/npc-attacks` 5/5, Living World cantina 9/9. Rebuild of the 5 changed files took 54 s (incremental script).

## 7. A day of uptime (measured)

- Idle CPU one hour after a restart: 2.5 % of one core (part 1's ship fix holds; before it, 12-16 %).
- Memory, sampled every 10 min all day (`DevKit/state/server-dive2/mem.tsv`): see the notes for the end-of-day
  numbers. Started at 4.9 GB.
- Databases: across backups from 12-06 to 12-08 nothing grows except `strings.db` (20 -> 37 MB once, when the item
  mods added their names). BerkeleyDB 884 MB total; `navareas` 267 MB is navmesh data.
- Runtime errors (every archived run log since 12-06, only lines after READY): apart from the 00:04 PANIC incident
  (part 1), nothing repeats. What remains is test-client noise (malformed ship-component commands), three decor items
  the server cannot create (known), and the skill-point corrections from part 1's fix healing old characters.

## Left for the owner

1. **Simulated buyer budget resets on every restart.** Its daily caps (10M a day, 1M per account, 5 per template) live
   only in memory, so each restart gives it a fresh budget. Fine for play? If not, they can be stored in the database.
2. **Simulated listings rarely turn over.** Expired system listings are only removed when a search reaches them, and
   the refill stops at 6,000, so listings past the first 100 results of a search can stay for good. **(suggested)**
   expire them in the hourly maintenance.
3. **Dead code that would misbehave if used:** `controlNearbyJukebox` / `playJukeboxMusicNearby` (Lua bindings no
   script calls) register a jukebox twice and destroy objects through raw pointers. Fix or remove before using.
4. **After a space death** the ship is stored by a task that waits while you are on a load screen; if you disconnect
   mid-load it keeps checking every 2 s until you log in. Harmless, noted.
5. **Slicing**: a failed weapon/armor slice no longer marks the item sliced, so it can be retried until it succeeds.
   Intended?
6. **(suggested)** A shorter save interval (5 -> 2 min) now that the crash wrapper exists: a save pauses 15-30 ms.
   Needs a new `bin/conf/core3engine.lua` (a settings change, so the owner's call).
7. **Windows shutdown / WSL stop**: untested whether a Windows shutdown gives core3 its SIGTERM save. Test it once
   when convenient (save something, shut down Windows, check after restart).
8. **(suggested)** `ShipAiAgent::isAttackableBy` takes the companion manager's mutex for every ship-vs-ship check;
   an "any wingmen out" flag would skip it. Not measurable at today's numbers.

## Owner answers and follow-up (2026-12-08 ~12:15)

Answers: "1A, 2A, 3A, 4B, 6A still in testing so faster is better, 7A".

- **1, 5, 6 kept as they are**: buyer budget resets on restart, slice retries allowed, 5-minute saves. Night
  question on `TaskTimeScale = 0.01`: kept while companions are in testing.
- **2 done, live 12:25** (backup `before-bazaar-expiry`): `doAuctionMaint` now hands unsold system listings past
  their expiry to `expireSale`, so the hourly pass clears them and the refill replaces them. The first pass removed
  1,331 of 6,000; the refill adds 250 a pass until the target is back. The maintenance log line now counts them.
- **Unit tests fixed** (night question 2): 269/269 pass. The 11 Solo vendors got `mobType = MOB_NPC` (as
  `structure_deed_vendor` already had), damage 1 (they are invulnerable) and no placeholder `objectName` (their
  `customName` is what shows). The dancer/musician buffers are `MOB_NPC`, the doctor droid `MOB_DROID`. The tests now
  allow Solo's mod-first TRE order, untyped Living World residents (`lw_res_*`, so they act like players, not NPCs)
  and `account_companion` without template attacks (it takes them from the character at call time).
- New DevKit scenario `gm/jawa-market-vendors`: the Weapon & Armor Dealer and the Jawa Buyer each open their
  conversation. It needs the player within 5 m and with line of sight (a first version stood too far away).
- Live checks as Testkit: smoke 2/2, gm/jawa-market-vendors 2/2, companion heal 4/4, living_world/cantina 7/7.
