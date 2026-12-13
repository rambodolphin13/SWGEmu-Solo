# Claude's fixes for the 2026-12-12 Codex reviews, and the deploy checklist

Claude, 2026-12-12 night. Answers `offline-time-codex.md`, `businesses-codex.md` and `nge-pets-codex.md` finding by
finding, adds offline-time rules 2, 3, 4, 6, 8 and 9, and lists what one deploy of all of it takes. **Deployed live 2026-12-13 06:46 (owner OK; backup
`20261213-063948-before-review-fixes`).** Commits on `solo-sandbox-edits` (local, not pushed): `43f8b0ce35` offline time, `b3d5fcf467` businesses,
`97e9dea225` pets; DevKit `a9bb7c9`.

## Offline time (`offline-time-codex.md`)

| Finding | Fix | Proof |
|---|---|---|
| Clock moved back: a negative charge added maintenance and power; installations moved their timestamp back and billed the same time twice | `StructureObjectImplementation::updateStructureStatus` clamps elapsed time at 0. `InstallationObjectImplementation::updateMaintenance` returns early when the clock is behind, keeping the timestamp; `updateHopper` skips when the clock is behind the hopper's last update. Vendors (rule 2) do the same. | `DowntimeClock.BackwardsClockBillsNothingAndNeverTwice`: Codex's sequence (-1 h, -1 h, back, +1 h) bills one hour. |
| A forward jump was only seen by the 60 s heartbeat, so the first structure to update paid the whole jump | `DowntimeMath::Running::sample`: `getTotalDowntime()` checks for a jump under the clock mutex before returning, counts it once and saves it; the heartbeat uses the same code. | `JumpCountsOnceWhetherReadBeforeOrAfterTheBeat` (structures before and after the beat shift the same 8 days; the total grows once), `ReaderLeavesOrdinaryGapsToTheBeat`. |

Still not covered at runtime, as Codex noted: harvester power use and hopper catch-up with real power (GM-made
harvesters have no power), and database failure handling. **Update 2026-12-13:** the harvester part is now covered
(`offline/harvester-power-before`/`-after`, fake 72 h stop: hopper 5,407 vs 5,405 expected, power and maintenance
only for running time); that run also found and fixed the GM read-out skipping the 48 h cap. Database failure:
fixed by reading (`DowntimeClock::isTracking`: nothing resets its absorbed downtime when the clock has no database),
not tested at runtime.

## New offline-time rules (owner's policy, 2026-12-10)

| Rule | What it does now | Where |
|---|---|---|
| 2 vendors | Maintenance, merchant XP (150/h) and the 28-day empty / 100-day strike clocks skip downtime; a clock behind counts nothing. Each vendor keeps `downtimeAbsorbed`, like structures. | `VendorDataComponent::applyServerDowntime` |
| 3 listing expiry, 8 listing age | At start, every listing's expiry and `listingCreatedTime` move forward by the downtime the listings haven't absorbed (`DowntimeClock::takeDowntime(KEY_LISTINGS)`); after a clock jump while running, the bazaar check does the same and reschedules auction expiry tasks. First run after deploy only syncs. | `AuctionManagerImplementation::initialize`, `checkAuctions` |
| 4 harvesters | A stop's hopper catch-up is capped at 48 h: past that, the hopper clock moves forward with the maintenance clock. | `InstallationObjectImplementation::updateMaintenance` |
| 6 veteran rewards | Count days the account logged in (own db `solo_days_played`). An account seen first starts at its calendar age, so nobody loses progress; from then on only days with a login (or a reward check) add one. `/getVeteranRewardTime` shows the same number. | `managers/offline/DaysPlayed.h`, `PlayerManagerImplementation`, `SelectCharacterCallback` |
| 9 Jawa black market | The rotation (start time, items, stock left) is saved with `setQuestStatus` after each rotation and purchase and restored after a restart. A changed item pool makes a new rotation. | `jawa_black_market_vendor.lua` |

Rule 6 note: a player who stays online across midnight gets the new day at the next login or reward check.

## Businesses (`businesses-codex.md`)

| Finding | Fix |
|---|---|
| Withdrawal and closing could drop credits past the cash/bank caps | `BusinessManager::creditRoom` (64-bit room across cash and bank); withdrawal and close refuse the whole transfer if it can't fit, leaving treasury, ledger and terminal unchanged. Scenario `business/credit-cap` (sandbox only). |
| A pass priced the whole interval at the latest state | `settle()` runs the pass up to now before a deposit, withdrawal, tier raise or upgrade start, under the terminal lock; checks run after it. A second pass at the same second counts nothing (`SettleThenPassAtSameTimeAddsNothing`, `UpgradeBoughtLateOnlyGetsTimeAfterPurchase`). |
| A restart swallowed real running time | The pass takes downtime from the server downtime clock: each business keeps `downtimeAbsorbed`, so 12:00 pass / 12:55 stop / 13:00 boot / 13:02 pass counts 57 min running and 5 min down (`RestartCountsRealRunningTime`, also across two restarts). A business never synced uses the old estimate once. |
| Transferred factories kept counting for the old owner | Transfer unlinks the factory (`onFactoryTransferred`, from `TransferstructureCommand`); production carries the factory owner read under the factory lock and is dropped (and the link removed) if it changed; startup and every pass drop links to factories that are gone or have a new owner (`refreshFactoryLinks`). |
| Depot links could conflict | Linking claims the depot under its own lock first (compare and set), then writes the business side, one lock at a time; each step rechecks and gives back its own claim if the business closed or linked another depot. A claim held by a business that no longer links the depot can be taken over. Harvests carry their source depot and only count for the depot the business links now. Startup reconciles both sides. A business must unlink its depot before linking another. |
| Founding didn't recheck the HQ | `foundBusiness` re-runs the type's HQ filter (`fitsHq`); refusing keeps the license. |
| Untracked `solo_economy` and depot sources | Committed in `b3d5fcf467`; they matched live except the one-line source-depot change. |

Not runtime-tested: factory transfer, competing depot links, the HQ switch (each needs a second character or
building). They are covered by reading and unit tests only.

## NGE pets (`nge-pets-codex.md`)

| Finding | State |
|---|---|
| Uncrafted creature deeds divide by zero | Already fixed and live before the review results came in (09:53, `PetDeedImplementation`, see the mod README). |
| 8 fighters lack attack and guard (mobile species) | The server-only `nge_pet_*` templates now set the borrowed species (222 for all 11 fighters, 213/214 for workers and the pit droid); `tools/pets.py` writes it. **Only newly made control devices get the commands**: a fighter redeemed before the fix needs a new deed. |
| Damage stuck at 1-1 | `SoloVendorDroid::applyTemplateDamage`: a droid from an `nge_pet_*` template with no module damage gets the template's damage, when the deed makes it and every time it is called (so existing droids are fixed on their next call). Crafted droids and module damage are untouched. |
| Tests had no `expect` | Codex rewrote `tools/tests.py` and the 18 scenarios (uncommitted in DevKit, Codex's work, passed in `codex-qa` at 10:29-10:32). Left to Codex. |

## Deploy checklist (needs the owner's OK)

One rebuild for all three. `StructureObject.idl` changes (from `80d8c0f3f6`), so it is a **full rebuild**.

1. `swg backup create --label before-review-fixes`.
2. Check the live copies equal git HEAD for everything below (`swg server compare`, `diff`): other sessions'
   uncommitted edits must not ride along.
3. Sync the C++: every file in `DevKit/state/biz/build.sh` `FILES` (the test build is live source plus exactly
   these), and scripts `custom_scripts/businesses/business_types.lua`, `custom_scripts/guide/pages.lua`,
   `custom_scripts/object/nge_pets/mobile/nge_pet_droids.lua`, `custom_scripts/screenplays/jawa_black_market_vendor.lua`,
   plus the `solo_economy` object scripts (already identical on live).
4. Build, restart. Check core3.log for template load errors and the lines `DowntimeClock`, `server downtime`,
   `operations:`.
5. Scenarios on live: `offline/maintenance-before` then a restart then `offline/maintenance-after`; `business/basic`,
   `business/cantina-income`, `business/upgrades`, `business/tier-up`, `business/depot-harvest`,
   `business/manufacturing`; `pets/nge-pets/*` (Codex's version). **Not** `business/credit-cap` on live: it empties
   the tester's credits.
6. In game (owner): a fighter droid from a new deed attacks and guards and hits for ~80-118; an old fighter droid
   called after the deploy hits for that too; the Jawa vendor shows the same stock after a restart.

## Sandbox results (2026-12-12, 21:50–22:20, sandbox `claude-review`, test build from ~/biz-build)

| Scenario | Result | Notes |
|---|---|---|
| business/credit-cap | PASS 11/11 | withdraw and close refused at the credit cap, treasury kept |
| business/basic, upgrades, cantina-income, tier-up | PASS (8, 14, 12, 19) | |
| business/depot-harvest, manufacturing | 16/17 | The one "missing step result" is the runner: the expected message is in events.jsonl both times ("You founded Harvest Test Mining", "You have no factory that isn't already working"). |
| offline/maintenance-before + harvester-before | PASS | pools 1,999 and 996 after paying |
| stop 4.5 min, start | log: "maintenance clock moved forward 264 s", "6000 listings moved forward 264 s" | rules 1, 3, 8 |
| paid house and harvester after the stop | chargedFor=58 s (time since start), pools 1,998 and 995 | the stop was not billed |
| pets deed_droideka, deed_battle_droid, chuba_deed | PASS | these only check the deed appears; droid damage and attack are **not** runtime-checked |

Not runtime-checked: factory transfer, two depots claimed at once, HQ re-check, vendor upkeep (rule 2), hopper
48 h cap (rule 4, needs a stop over 48 h), veteran days (rule 6), Jawa rotation across a restart (rule 9; the script
loads without errors). Scenario fixes: DevKit 2fb60e4, a76af3c (revive and stand first; cell find inside the house).
