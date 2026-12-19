# Businesses v2: running in the background

Status: **built (Claude, 2026-12-10 night)**; test results and deploy state are in section 6. Goal 5 in `GOALS.md`.
Builds on v1 (`BUSINESS-V1.md`). Follows the owner-approved offline-time policy
(`docs/offline-time/OFFLINE-TIME-POLICY.md`, answers of 2026-12-10) and the economy ledger (goal 16).

## 1. What v2 adds

- **An operations pass** every hour (`operationsIntervalMinutes`) for every business: upkeep and income.
- **Weekly upkeep** per tier, taken from the treasury bit by bit as the server runs. A credit sink.
- **Overdue upkeep**: when the treasury can't pay, the rest becomes debt. While in debt the business earns nothing
  and can't raise its tier. A deposit pays the debt first. Nothing is destroyed or repossessed.
- **The Cantina and Casino is on.** It earns from simulated patrons (simulate far away): each hour about
  `patronsPerHour` customers spend at the bar, a share of them gamble, and the house keeps its edge. Credits are
  created, so every one is written to the ledger, and earnings are capped per UTC day.
- **Ledger lines** for every business credit movement (`bin/log/economy-ledger.jsonl`).
- **GM tools**: `/server business ...` (section 5).

## 2. Time rules (offline-time policy)

| Case | Upkeep | Income |
|---|---|---|
| Server running | charged for the time that passed | earned for the time that passed, up to the daily cap |
| Server stopped | frozen for the part of the stop that earns nothing; **paid for the hours caught up** (owner 2026-12-18, `docs/offline/OFFLINE-POLICY.md` decision 1). A business already overdue, or whose treasury can't pay for the caught-up hours, catches none up | caught up at the first pass after the start, **at most 48 h** (`config.lua` `Core3.Offline.CatchUpHours` since offline decision 4; answer 4) |
| Clock moved back | nothing counted; the clock restarts | same |
| Clock jumped forward more than 7 days while running | treated as a stop (upkeep only for the caught-up hours) | capped like a stop |
| Terminal not in its HQ, or the HQ changed hands | none ("closed") | none |

The clock is `lastOperatedAt`, saved on the terminal with the treasury, so the two are always saved together:
a crash cannot pay a business twice. A business founded before v2 starts its clock at its first pass (nothing is
owed or earned for the time before).

Daily cap: a pass that covers less than a day may earn up to `dailyIncomeCap` minus what was earned that UTC day.
A catch-up pass that covers more than a day may earn the cap for each day it covers (48 h = twice the cap).

## 3. Finding every business

Cell contents of player buildings load lazily, so the pass can't rely on HQs being loaded. Every business terminal is
listed in questdata `solo:businessRegistry` (saved with the periodic save). A business joins it when founded, the
first time its owner opens the terminal menu, or when its depot reports a harvest; it leaves when closed, or when the
pass finds it gone. **v1 businesses join only after one of those**, so the owner should open each one's terminal once.

## 4. Numbers (placeholders for the owner)

| | Mining Company | Cantina and Casino |
|---|---|---|
| Upkeep a week, tiers I-V | 0 / 5,000 / 15,000 / 40,000 / 80,000 | 10,000 / 25,000 / 50,000 / 90,000 / 140,000 |
| Patrons an hour | - | 12 / 24 / 36 / 48 / 60 |
| Daily cap | - | 7,000 / 14,000 / 25,000 / 40,000 / 60,000 |
| Tier costs | 50k / 150k / 400k / 1M | 75k / 200k / 500k / 1.2M |
| Milestones I->II | 250,000 units, 5 types | 300 patrons, 50,000 credits wagered |

Patron spending: 20 credits at the bar (x 0.8-1.2), 30 % gamble 250 credits each (x 0.8-1.2), house edge 8 %.
Tier I: 12 patrons an hour spend about 240 at the bar; 3.6 gamblers wager about 900, of which the house keeps 72.
That is about **310 credits an hour, ~7,500 a day, capped at 7,000**, minus ~1,430 a day of upkeep: **about 5,500 a
day net**. The cap is what actually limits income at every tier. Mining tier I keeps v1's "no upkeep" so existing
companies aren't charged until they raise their tier.

### More income types (on since 2026-12-17)

Two more types use the same income engine (any type with an `income` table and per-tier `patronsPerHour` /
`dailyIncomeCap` earns). They create credits, so they stayed `enabled = false` in `business_types.lua` until the
owner's yes; both have been on live since 2026-12-17 18:50 (sandbox tests `business/troupe-income` and
`business/clinic-income` 12/12 each). No gambling (`gambleShare = 0`): income is patrons x spend. Milestones use `patrons_served` and
`credits_earned`. Designs: `BUSINESS-TYPES.md` sections 6 and 7. Numbers are placeholders, a little below the
Cantina and Casino.

| | Entertainment Troupe (`entertainment_troupe`) | Medical Clinic (`medical_clinic`) |
|---|---|---|
| HQ (template path contains) | `theater` (city theater), `player_guildhall`, large houses | `hospital` (city medical center), large houses |
| Spend per patron | 30 (tickets) | 45 (treatments) |
| Patrons an hour, tiers I-V | 8 / 16 / 24 / 32 / 40 | 5 / 10 / 15 / 20 / 25 |
| Daily cap | 6,000 / 12,000 / 18,000 / 24,000 / 30,000 | 5,500 / 11,000 / 16,500 / 22,000 / 27,500 |
| Upkeep a week | 8,000 / 20,000 / 42,000 / 75,000 / 120,000 | 8,000 / 20,000 / 40,000 / 72,000 / 112,000 |
| Tier costs | 60k / 170k / 420k / 1M | 60k / 160k / 400k / 1M |
| Milestones I->II | 250 audience, 30,000 earned | 150 patients, 30,000 earned |
| Tier I net a day | about 5,760 - 1,140 = **4,600** | about 5,400 - 1,140 = **4,300** |

Large houses = `player_house_corellia_large`, `player_house_generic_large`, `player_house_naboo_large`,
`player_house_tatooine_large`. To turn one off or on: change `enabled`, sync the file, restart (no rebuild). Each pass
multiplies spend by a random 0.8-1.2, as for the Cantina and Casino, so a single long GM `simulate` can land well below
patrons x spend; hourly passes average out.

## 4b. Manufacturing Works (built 2026-12-10 night, on)

A third type that makes no credits, so it is `enabled = true`. Found it in a house, guild hall or merchant tent, then
**Business -> Link a factory** picks one of your factories (as many as the tier allows: 2 / 4 / 6 / 8 / 10). The factory
keeps working exactly as before; every item it makes counts as `items_manufactured`, and each different item as
`product_types` at the current tier. **Unlink all factories** gives them back. Tier I->II: 5,000 items and 3 different
products, 50,000 credits; upkeep from tier II like the Mining Company. Not counted: production in the first 2 minutes
after a start (the factory list is rebuilt by the first pass), and production while upkeep is overdue.

## 5. GM tools (admin 15)

```
/server business list
/server business pass [oid]
/server business simulate <oid|target> <upHours> [downHours]
/server business counter <oid|target> <key> <n>
/server business register <oid|target>
/server business info <oid|target>
```

`simulate` runs one pass as if `upHours` of running and `downHours` of downtime had passed (the clock still moves to
now). Kit: `swg business types/check/ledger` and the Dev Hub Businesses tab (DevKit 1a7f7d8).
## 6. Tests and deploy

- Build: live source + the v2 files compile and link (clang 19, RelWithDebInfo, `~/biz-build` in WSL, 2026-12-10).
- Unit tests `tests/BusinessOperationsTest.cpp` (the time and money rules in `BusinessOperationsMath.h`): **14/14
  pass** (10 for v2, 4 for the v3 upgrade tracks) (`core3 runUnitTests --gtest_filter=BusinessOperations*` in a scratch folder): first pass, normal hour,
  short stop (upkeep frozen, income counted), 10-day stop capped at 48 h, clock back, 30-day forward jump, 7 days not
  a jump, upkeep carry over a week of hourly passes, patron carry, daily cap.
- **Not yet run in game.** Putting a test core3 into a restore sandbox needs root in WSL, which the overnight auto
  mode refused; scenario `DevKit/scenarios/business/cantina-income.json` is written and waits for a sandbox with this
  build. **Not deployed.**

## 7. Code

- `src/server/zone/objects/tangible/business/BusinessManager.*`: `startOperations` (from
  `ZoneServerImplementation::startManagers`), `runAllPasses`, `runPass`, `operate`, registry, `writeLedger`.
- `BusinessDataComponent.h`: `lastOperatedAt`, `upkeepDebt`, carries, `incomeDay/incomeToday`, `creditsEarned`,
  `creditsUpkeep` (new serialized fields; old saves load with zeros).
- `src/server/zone/objects/creature/commands/ServerBusinessCommand.h`, registered in `ServerCommand.h`.
- `bin/scripts/custom_scripts/businesses/business_types.lua`: `BusinessConfig` v2 fields, per-tier `upkeep`,
  `patronsPerHour`, `dailyIncomeCap`, type `income`.

Real bets: slot and roulette bets placed at gambling terminals inside the HQ of a business with income count toward
its `credits_wagered` milestone (and `player_wagers`); the credits themselves still leave the world as before.

## 8. Not in v2 (next)

- The house edge of real players' bets going to the business (today the bets only count toward milestones).
- Living World residents visiting a player's cantina in person when the player is near (act up close).
- Staff, upgrade tracks, specializations, links, co-owners.
- A ledger line is written before the periodic save; after a crash the ledger can show income the world lost (never
  the reverse).
