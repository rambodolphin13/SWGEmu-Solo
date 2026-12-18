# Businesses v4: every type, and the shared features (2026-12-17 night)

Owner, 2026-12-17: "go ahead and work overnight to get all of those business's started, I think also with the
creature ranch we should have a farm as well", then "work on" the features missing for every business, and "the
business's workers should be added, but not fully part of the living world stuff" (Living World stays paused).

Status: built and tested in a sandbox only. The new types are `enabled = false` on live until the owner turns them on;
the shared features are on for every business once this build is deployed. Test results are in ISSUES.md and
OVERNIGHT-NOTES.md.

Data: `MMOCoreORB/bin/scripts/custom_scripts/businesses/business_types.lua`. Code: `BusinessManager.cpp/.h`,
`BusinessDataComponent.h`, `BusinessSuiCallback.h`, `ServerBusinessCommand.h`, `CityManagerImplementation.cpp`.
Numbers are placeholders for the owner to tune.

## 1. The ten new types

| Type | HQ | Customers | Tier I | Produces |
|---|---|---|---|---|
| Trading House | merchant tent, house, guild hall, diner | shoppers, 50 cr | 5/h, cap 6,000/day | - |
| Casino | cantina, guild hall, large houses, diner | guests, 10 cr + every guest bets 300 (house edge 10 %) | 6/h, cap 6,000 | - |
| Mercenary Company | guild hall, large houses | contracts, 500 cr | 0.5/h, cap 6,000 | - |
| Bounty Hunters' Guild | guild hall, large houses | bounties, 750 cr | 1 every 3 h, cap 6,000 | - |
| Hunters' Guild | guild hall, house, barn | hunts, 200 cr | 1/h, cap 4,800 | 120 units/h: wild meat, hide, bone |
| Smugglers' Guild | guild hall, cantina, large houses | runs, 1,000 cr | 1 every 4 h, cap 6,000 | - |
| Space Trading Company | garage, guild hall, shuttleport, large houses | cargo runs, 1,250 cr | 1 every 5 h, cap 6,000 | - |
| Creature Ranch | barn, house, garage | livestock buyers, 150 cr | 1.5/h, cap 5,000 | 150 units/h: domesticated meat, milk, eggs, wool |
| Farm (new) | barn, house, merchant tent | market buyers, 40 cr | 4/h, cap 4,000 | 200 units/h: grain, vegetables, fruit, fungi |
| Property Company | house, guild hall | rent payments, 60 cr | 4/h, cap 5,500 | - |

Every type: tiers I-V with upkeep 8,000 / 20,000 / 42,000 / 75,000 / 120,000 a week and tier costs 60,000 / 170,000 /
420,000 / 1,000,000; customers and caps scale x1 to x5; milestones are customers served and credits earned (plus units
produced for the three producing types). Each also gets the three upgrade tracks.

**Producing types** (Farm, Creature Ranch, Hunters' Guild) need a Resource Depot (Business -> Link Resource Depot, like
the Mining Company). Each pass puts `unitsPerHour` x the pass's hours (x Capacity and bonuses) into the depot. First
each linked buyer's share for the pass (its supply link's units) is grown in a class that buyer accepts; the rest is
one of the type's classes picked at random among those with a current spawn on the HQ's planet (SWG-130, 2026-12-18:
before, the whole pass was one random class, so a feed link could come up empty). The depot log shows
"+N <resource> (<class>) from <business>" for each. With no depot linked, or upkeep overdue, nothing is
produced. Downtime catch-up follows the income rule (at most 48 h, and upkeep is paid for those hours: offline decision 1, 2026-12-18).

New in the code for the types: `customers` (the in-game word for a type's customers; the overview says "Shoppers:
about 5 an hour"), `produce` and `unitsPerHour`, the counter `units_produced`, and ", produced N/N" in pass results.

## 2. Shared features (every business)

### Links and supply chains (BUSINESS-PROGRESSION.md section 5, BUSINESS-TYPES.md "Supply chains")
- **Business -> Link a business** lists your other businesses that make a natural pair with this one (BusinessLinks,
  20 pairs) and have a free slot. "Your" means: the same owner, a shared partner, or the same guild.
- Link slots by tier: 2, 2, 3, 3, 4. A link's level is the lower of the two tiers.
- Both businesses get the pair's bonus x the level (e.g. +5 % customers a level) while both are open. All links
  together give at most +25 %. The bonus raises customers and the daily cap (and production for producing types).
- **Supply links** (Farm -> Cantina, Ranch -> Cantina, Farm -> Ranch, Mining -> Space Trading): every pass the
  buyer buys `unitsPerHour` x level of matching resources from the supplier's Resource Depot, at `pricePerUnit`,
  treasury to treasury (moved credits, not new ones; ledger flows `business_supply_buy` / `business_supply_sale`).
  The buyer's bonus for that link needs the last delivery in full ("paused: waiting for a full supply delivery").
  This is the first way a Mining Company earns credits.
- **Business links** shows every link, its level, bonus and state, and removes one.
- A business that closes is dropped from its partners' links at their next pass.

### Staff (owner: workers, not Living World)
- **Business -> Staff**: hire workers by role (BusinessStaff: bartender, croupier, shopkeeper, performer, nurse,
  farmhand, rancher, tracker, guard, clerk; each role fits certain types). Places by tier: 2, 3, 4, 5, 6.
- Each worker adds its bonus (4-5 %; all staff together at most +25 %) and its wage (1,200-1,800 a week) to upkeep.
- Workers stand around the Business Terminal as NPCs while the business is open: unattackable, no aggression, their
  own name ("Bartender (Link Cantina)"). They are not saved: every pass (and every hire) puts back whoever is
  missing, and a closed business (terminal moved, HQ sold, upkeep overdue) has none. They are not Living World bots.
- Mining and Manufacturing have no roles yet (they have no customers for a bonus to raise).

### Partners and guild ownership (section 1)
- **Business -> Partners** (owner only): add up to 4 partners by first name, or remove them.
- **Business -> Make guild-owned** (owner only): the owner's guild; its leader and members with accept or kick rights
  run it, every member sees it and can deposit.
- Who can do what: the owner does everything. Partners and guild officers deposit, raise the tier, buy upgrades, hire
  staff, link businesses, depots and factories, and take landmarks. Guild members see the overview and log and
  deposit. Only the owner withdraws, renames, closes, and chooses partners and the guild.
- Not in v1: shares and profit split, partners' businesses counting toward their own limit, the business showing in
  a partner's list of businesses, selling or handing the business over.

### City tax and city growth
- A business whose HQ stands in a player city pays the city `cityTaxShare` (5 %) of what it earns from customers. Supply
  sales between linked businesses are not taxed (credits moved between the owner's own treasuries). The tax is
  moved from the business treasury to the city treasury after the pass (ledger flow `business_city_tax`); the pass
  result shows ", city tax N".
- An open business counts toward its city's size at the city's regular update: 1-5 citizens by tier
  (`cityResidents`). Until the first business pass since the server started, a city update waits 10 minutes, so a
  restart can't shrink a city that relies on its businesses.
- On this server growth from businesses changes nothing yet: the solo city tuning (`CitizensPerRank = {1, 1, 1, 1, 1}`
  in city_manager.lua, owner 2026-05-10) lets a city grow with its mayor alone. Business residents only matter if
  those numbers are raised (owner's call; OVERNIGHT-NOTES).
- Not in v1: a mayor-set tax rate (fixed 5 % for now), the city status window showing business residents.

### Landmarks (section 2)
- **Business -> Landmarks**: famous places in NPC cities (BusinessLandmarks: Chalmun's Cantina, Mos Espa, Theed and
  Coronet cantinas, the Lucky Despot, the Mos Eisley Starport and Theater). One business on the server runs each.
- Needs tier III and a buy-in from the treasury (1-1.5 million; a sink, gone for good). Gives +35-50 % customers,
  +25 % to every link of the business, and 20,000-30,000 a week more upkeep. It can be given up (nothing back), and
  a business that closes gives it up.
- Not in v1: standing in the landmark to claim it, the reputation requirement and takeover quest, the plaque, NPC
  staff working for you there, rivals. The building is not touched.

## 3. Test tools
- `/server business tier <oid> <1-5>`: set the tier (GM tests).
- `/server business info <oid>` now also prints `business features <oid> links= partners= guild= staff= landmark=
  bonus= extraUpkeep= supplyBought= supplySold= cityTax=`.
- Scenarios: `business/<type>-income` for each new type; `business/shared-features` (links, supply, staff,
  landmark; GM only); `business/partners` (paired: the second character as a partner, who deposits, hires and raises
  the tier). 2026-12-18: `business/supply-ranch` (Ranch -> Cantina and Farm -> Ranch, depots renamed so the link menu
  tells them apart), `business/supply-mining` (Mining -> Space Trading), `business/guild` (paired: guild hall, guild,
  member and officer rights), `business/city-tax` then, after a sandbox restart, `business/city-wait` (player city,
  tax, forced city updates before and after the first pass; check the sandbox log for "from businesses" and
  "not known yet"). Run producer and depot tests on a fresh sandbox: a leftover Resource Depot from an earlier run
  gets picked when linking.
