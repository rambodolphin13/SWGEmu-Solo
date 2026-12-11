# Businesses v1: what is built

Status: **live on the server** (Claude, built and deployed 2026-12-07; test `DevKit/scenarios/business/basic.json`
passes 7/7). Goal 5 in `GOALS.md`. Built in parallel
with the Resource Depot (goal 24, `docs/resource-depot/RESOURCE-DEPOT.md`), as the owner asked on 2026-12-07.

The design is in `BUSINESS-TYPES.md` and `BUSINESS-PROGRESSION.md`. v1 is the frame every business type sits on,
plus the first type, the **Mining Company**.

## Rule for v1: no new credits

Goals 10, 11 and 16 say persistent business income waits for the offline-time and accounting rules. So v1 makes
**no credits on its own**: the treasury holds only what the owner puts in, withdrawals give it back, and raising a
tier removes credits (a sink). The Mining Company's output is the resources its harvesters already make.
Types that would create credits (Cantina and Casino, from bot customers) are defined but switched off.

## How it works in game

1. **Business License**: structure deed vendor, "Business Licenses", 25,000 credits.
2. Stand **inside a building you own** and use the license ("Found a business here"). Pick a type that suits the
   building, then name the business. The building becomes the HQ and keeps its normal use. One business per
   building; at most `maxPerCharacter` (3) businesses per character.
3. A **Business Terminal** (a data-terminal decor piece) appears in your inventory. Place it in the HQ like
   furniture. It works only while it stands in the HQ (the overview and log can be read anywhere).
4. Terminal radial (owner only in v1):
   - **Business overview**: type, tier, HQ, treasury, linked depot, progress to the next tier, lifetime totals.
   - **Business** → Treasury: deposit / withdraw (cash), Raise tier, Link / Unlink Resource Depot (types that
     need one), Log, Rename, Close the business (type CLOSE; the treasury goes to your bank, the depot stays yours).
5. **Mining Company**: link one of your Resource Depots. Everything its linked harvesters bring into the depot
   counts as "units harvested", and each new resource counts once per tier as "resource types handled".
6. **Raise tier** when every milestone of the current tier is met and the treasury holds the tier's cost. The cost
   is removed; the milestone counters start again at the new tier.

## Data-driven types

`MMOCoreORB/bin/scripts/custom_scripts/businesses/business_types.lua` holds every type: name, which HQ buildings
fit (template path contains one of `hq`), whether it needs a depot, and per tier the cost and milestones. The server
reads it the first time a business is used after a start, so a change needs a restart (no rebuild). Today:

| Type | Enabled | HQ | Milestones I→II (placeholders) | Cost I→II |
|---|---|---|---|---|
| Mining Company | yes | player houses, guild halls, merchant tents | 250,000 units harvested, 5 resource types | 50,000 |
| Cantina and Casino | **no** (makes credits from bots: waits for goals 11/16) | city cantina, large Tatooine house, guild hall | 200 patrons, 100,000 credits wagered | 75,000 |

Mining tiers go to V (1M / 3M / 8M units; 12 / 25 / 40 types; 150k / 400k / 1M credits).

## Code

- `src/server/zone/objects/tangible/business/`
  - `BusinessDataComponent.h`: the books, saved on the terminal (type, name, owner, HQ, depot, tier, treasury,
    milestone counters per tier and lifetime, resources seen, 200-entry log, credits in / out / spent).
  - `BusinessManager.h/.cpp`: loads the types; founding, overview, treasury, tier up, depot link, rename, close;
    `recordHarvest`, called by the depot sweep.
  - `BusinessSuiCallback.h`, `BusinessTerminalMenuComponent.h/.cpp` (also the license's menu).
- Depot side: `ResourceDepotDataComponent.businessID`; the sweep reports each harvester's haul to the business.
- Owned businesses are listed on the character (`PlayerObject` screenplay data `SoloBusiness/owned`), which is how
  the per-character limit is counted.
- Credits moved or removed write a `TransactionLog` entry (`PLAYERMISCACTION`, state `business`), so goal 16 can
  count them.
- Client files: the `DevKit/mods/solo_economy` mod (Business Terminal from `frn_all_data_terminal_free_s1`, Business
  License from the garage deed look), shared with the Resource Depot.

## Not in v1 (next)

- Staff, upkeep, upgrade tracks, specializations, links between businesses, co-owners and guilds, landmarks.
- Any credit income (needs the goal 11 and 16 rules), so the Cantina and Casino stays off.
- Owner challenges for tiers IV–V and crafted parts in tier costs.
- Linking harvesters straight to a business (today they go through the depot).

## Open questions for the owner

- Prices: license 25,000; Mining tier costs 50k / 150k / 400k / 1M. Right ballpark?
- Is 3 businesses per character right?
- Closing: should a closed business refund anything (today: only the treasury)?
