# Business v4 economy check (goal 16)

Claude, 2026-12-18 evening. Goal 16 check of business v4 (live since 2026-12-18 17:04) against the design rule
**"credits have to leave the world: every new source of credits gets a matching sink"**.

This is analysis only: no code or balance changes, and live was untouched except read-only kit queries. The owner
called every number a placeholder to tune after playing; this doc gives real figures to tune from. Every
**(suggested)** item is a proposal until the owner decides.

Sources (line numbers are Solo `fae4c2efb1`, which matches what live runs, core3 `269107dd`):
- `MMOCoreORB/bin/scripts/custom_scripts/businesses/business_types.lua` (**types.lua** below)
- `MMOCoreORB/src/server/zone/objects/tangible/business/BusinessManager.cpp` (**BM**), `BusinessOperationsMath.h`
  (**Math**) and `BusinessDataComponent.h` (**Data**)
- city treasury: `CityManagerImplementation.cpp` (**CMI**); bazaar buyer: `AuctionManagerImplementation.cpp` (**AMI**)
- G6: `custom_scripts/businesses/supply_contracts/config.lua`; banking: `custom_scripts/banking/banking_config.lua`

Two upkeep rules are modelled throughout:
- **Live rule** (live now): upkeep is charged only for the hours the server ran. Income is caught up for up to 48 h of
  each stop (BM 2210-2234 charges `running`; income uses `incomeSeconds` = running + min(down, 48 h), Math 71-90).
- **Pending rule** (goal 11 decision 1, owner 2026-12-18; in progress in sandbox `claude-offline`, uncommitted
  working-tree diff of BM and Math): caught-up hours pay their upkeep too. A business whose treasury can't cover
  running + caught-up upkeep catches up nothing (`upkeepSeconds`, `canPayCatchUp`). Harvesters also pay maintenance
  and power for their caught-up hours (at most 48 h; `InstallationObjectImplementation.cpp`). The C++ diff is final
  unless that session's sandbox tests turn something up; it is neither committed nor live yet.

## 1. Every flow

| # | Flow | Kind | Formula / rule | Where | Ledger flow |
|---|---|---|---|---|---|
| 1 | Customer income (13 types) | **Created** | customers = `patronsPerHour` × C × hours (fractions carry); earned = customers × `spendPerPatron` × U(0.8-1.2) + round(customers × `gambleShare`) × `betPerGambler` × U(0.8-1.2) × `houseEdge`, cut to the daily cap | BM 2236-2296 | `business_income` (created) |
| 2 | Daily cap | Limit on 1 | cap = `dailyIncomeCap` × C per UTC day; a pass that covers ≤ 24 h may earn cap − earned today; a pass covering > 24 h may earn cap × hours/24 **and ignores what was earned today** | BM 2258-2267, Math 114-122, Data 413-423 | - |
| 3 | 48 h downtime catch-up | **Created** | income hours = running + min(down, 48 h) per stop. Live: no upkeep for the caught-up hours. Pending: upkeep for them too | Math 71-90, BM 2124-2179 | `business_income` |
| 4 | Capacity factor C | Multiplier on 1, 2, 9 | C = (1 + 0.10 × Capacity level) × (1 + links + staff + landmark); links ≤ +25 %, staff ≤ +25 %, landmark traffic +35-50 % (no cap) | BM 2237, 2472-2486, 3165-3217 | - |
| 5 | Upkeep | **Removed** | weekly `upkeep` × (1 − 0.08 × Efficiency level) + staff wages + landmark upkeep, prorated per second of running time (pending: + caught-up time). An empty treasury makes it debt; with debt there's no income, production or supply | BM 2210-2234, 3219-3236; Data 382-410 | `business_upkeep` (destroyed) |
| 6 | Staff wages | **Removed** (part of 5) | 1,200-1,800 a week per worker; 2-6 places by tier | types.lua 616-627, BM 3744-3775 | in `business_upkeep` |
| 7 | Tier-ups | **Removed** | tier I→II … IV→V `cost` from the treasury: 60,000 / 170,000 / 420,000 / 1,000,000 (Cantina 75,000 / 200,000 / 500,000 / 1,200,000; Mining and Manufacturing 50,000 / 150,000 / 400,000 / 1,000,000) | BM 1076-1125 | `business_tier_up` (destroyed) |
| 8 | Upgrades | **Removed** | Efficiency 20,000 / 60,000 / 150,000 / 350,000 / 800,000 (1.38 M); Capacity 30,000 / 90,000 / 220,000 / 500,000 / 1,100,000 (1.94 M); Prestige 25,000 / 75,000 / 180,000 / 420,000 / 950,000 (1.65 M) | types.lua 529-563, BM 2591-2647 | `business_upgrade` (destroyed) |
| 9 | Landmark buy-in | **Removed** | 1,000,000-1,500,000 once from the treasury; +20,000-30,000 a week upkeep; given up for nothing | types.lua 632-647, BM 4213-4297 | `business_landmark` (destroyed) |
| 10 | Business Licence | **Removed** | 25,000 at the Structure Dealer (+ a 50,000 Resource Depot for Farm, Ranch, Hunters' Guild) | `structure_deed_vendor.lua` 256, 284 | **none** (vendor purchase, not in the economy ledger) |
| 11 | Deposit / withdraw / close refund | Transfer | cash → treasury (owner, partners, guild members); treasury → owner's cash (owner only); close: treasury → owner's bank. Upkeep debt is dropped at close | BM 1015-1074, 1434-1499 | `business_deposit` / `_withdraw` / `_close` (transferred) |
| 12 | Supply chain payment | Transfer | buyer pays supplier `unitsPerHour` × level × income hours × `pricePerUnit`, treasury to treasury; unpaid units refunded | BM 3465-3639, types.lua 586-594 | `business_supply_buy` / `_sale` (transferred) |
| 13 | City tax 5 % | Transfer | 5 % of each pass's earned → the player city's treasury | BM 2276-2282, 3643-3677 | `business_city_tax` (transferred) |
| 14 | City treasury afterwards | Sink **or** transfer back | City maintenance (civic structures, decorations, trainers, terminals, specialization) is a real sink; the mayor can take 10,000-50,000 a day back to the bank (24 h cooldown) | CMI 518-597, 900-1040; `CityRegion.idl` 491-498 | not in the economy ledger |
| 15 | Farm / Ranch / Hunters' Guild output | **Resources from nothing** | units = `unitsPerHour` × C × income hours into the linked depot, from the HQ planet's current spawns; linked buyers' share first (SWG-130) | BM 1939-2113, 2300-2312 | depot log only |
| 16 | Supply link, buyer side | **Resource conversion** (resources destroyed) | units leave the supplier's depot and go nowhere; the buyer's link bonus needs the last delivery in full | BM 3527-3638, 3185-3189 | `business_supply_buy` |
| 17 | Mining Company income | Transfer | only via the Mining → Space Trading supply link (any resource, 3 cr a unit) | types.lua 593-594 | `business_supply_sale` |
| 18 | G6 supply contracts | Created once (bounded) | `city:mos_eisley` seeded once with 20,000; pays 2,000 per 10 foraged Maroj melons (items destroyed). Issuer is an NPC kitchen; player businesses are not issuers in v1 | `supply_contracts/config.lua` 35-37, 47 | its own ledger (`supply_contracts/ledger.lua`) |
| 19 | Banking v1 | No touch | interest off (`interestEnabled = false`); tier fees and transfer surcharges are sinks. Business money moves as cash (withdraw) or bank (close), with no bank fee | `banking_config.lua` 9-17 | - |
| 20 | Simulated bazaar buyer | Created (not business v4) | buys crafted items in its pool (food, components ...) for new credits, ≤ 1,000,000 per account and 10,000,000 in all a day; raw resource stacks are not in the pool | AMI 1474-1490, 1350, 1627-1628 | `buyer_purchase` |

Per business, money flows **in** only through 1/3 (created) and 11/12 (transfers). It flows **out** through 5-9
(destroyed) and 11-13 (transfers). Flows 10 and 14 never reach `economy-ledger.jsonl`.

## 2. The numbers

Formulas, per business, for a server that is running (C = 1 unless stated):
- created/day = min(`patronsPerHour` × 24 × (`spendPerPatron` + `gambleShare` × `betPerGambler` × `houseEdge`), `dailyIncomeCap`).
  The jitter averages 1.0 over a day's 24 passes. Where the cap binds, the day's total sits about 1 % under the cap,
  because the jitter's upper half is clipped.
- removed/day = weekly upkeep / 7 (+ wages / 7 + landmark upkeep / 7).
- Live rule with downtime share d (every stop ≤ 48 h): created/day stays the same (each stop is caught up) and
  removed/day = upkeep / 7 × (1 − d). Live core3.log shows 41 h 55 min stopped between 12-13 and 12-18 (about 137 h),
  so **d ≈ 31 %**. With the pending rule, d drops out: a stop up to 48 h counts as running, and a longer stop costs
  and earns nothing beyond 48 h.
- City tax (HQ in a player city) moves 5 % of created/day to the city. It is a transfer: see section 5, point 3.
- Mining Company and Manufacturing Works create nothing. They are pure sinks: 0 / 5,000 / 15,000 / 40,000 / 80,000
  a week by tier.

### Per type and tier (running server, no bonuses)

| Type | Tier | Customers/day | Cr per customer | Rate-limited cr/day | Cap/day | **Created/day** | Binds | Upkeep/day | **Net/day** | Net/week | Upkeep/income | Net/day, live rule at 31 % downtime | Units/day (from nothing) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Mining Company | 1 | - | - | - | - | **0** | - | 0 | **0** | 0 | - | 0 | - |
| Mining Company | 2 | - | - | - | - | **0** | - | 714 | **-714** | -5,000 | - | -493 | - |
| Mining Company | 3 | - | - | - | - | **0** | - | 2,143 | **-2,143** | -15,000 | - | -1,479 | - |
| Mining Company | 4 | - | - | - | - | **0** | - | 5,714 | **-5,714** | -40,000 | - | -3,943 | - |
| Mining Company | 5 | - | - | - | - | **0** | - | 11,429 | **-11,429** | -80,000 | - | -7,886 | - |
| Manufacturing Works | 1 | - | - | - | - | **0** | - | 0 | **0** | 0 | - | 0 | - |
| Manufacturing Works | 2 | - | - | - | - | **0** | - | 714 | **-714** | -5,000 | - | -493 | - |
| Manufacturing Works | 3 | - | - | - | - | **0** | - | 2,143 | **-2,143** | -15,000 | - | -1,479 | - |
| Manufacturing Works | 4 | - | - | - | - | **0** | - | 5,714 | **-5,714** | -40,000 | - | -3,943 | - |
| Manufacturing Works | 5 | - | - | - | - | **0** | - | 11,429 | **-11,429** | -80,000 | - | -7,886 | - |
| Cantina and Casino | 1 | 288 | 26 | 7,488 | 7,000 | **7,000** | cap | 1,429 | **5,571** | 39,000 | 20 % | 6,014 | - |
| Cantina and Casino | 2 | 576 | 26 | 14,976 | 14,000 | **14,000** | cap | 3,571 | **10,429** | 73,000 | 26 % | 11,536 | - |
| Cantina and Casino | 3 | 864 | 26 | 22,464 | 25,000 | **22,464** | rate | 7,143 | **15,321** | 107,248 | 32 % | 17,535 | - |
| Cantina and Casino | 4 | 1152 | 26 | 29,952 | 40,000 | **29,952** | rate | 12,857 | **17,095** | 119,664 | 43 % | 21,081 | - |
| Cantina and Casino | 5 | 1440 | 26 | 37,440 | 60,000 | **37,440** | rate | 20,000 | **17,440** | 122,080 | 53 % | 23,640 | - |
| Entertainment Troupe | 1 | 192 | 30 | 5,760 | 6,000 | **5,760** | rate | 1,143 | **4,617** | 32,320 | 20 % | 4,971 | - |
| Entertainment Troupe | 2 | 384 | 30 | 11,520 | 12,000 | **11,520** | rate | 2,857 | **8,663** | 60,640 | 25 % | 9,549 | - |
| Entertainment Troupe | 3 | 576 | 30 | 17,280 | 18,000 | **17,280** | rate | 6,000 | **11,280** | 78,960 | 35 % | 13,140 | - |
| Entertainment Troupe | 4 | 768 | 30 | 23,040 | 24,000 | **23,040** | rate | 10,714 | **12,326** | 86,280 | 47 % | 15,647 | - |
| Entertainment Troupe | 5 | 960 | 30 | 28,800 | 30,000 | **28,800** | rate | 17,143 | **11,657** | 81,600 | 60 % | 16,971 | - |
| Medical Clinic | 1 | 120 | 45 | 5,400 | 5,500 | **5,400** | rate | 1,143 | **4,257** | 29,800 | 21 % | 4,611 | - |
| Medical Clinic | 2 | 240 | 45 | 10,800 | 11,000 | **10,800** | rate | 2,857 | **7,943** | 55,600 | 26 % | 8,829 | - |
| Medical Clinic | 3 | 360 | 45 | 16,200 | 16,500 | **16,200** | rate | 5,714 | **10,486** | 73,400 | 35 % | 12,257 | - |
| Medical Clinic | 4 | 480 | 45 | 21,600 | 22,000 | **21,600** | rate | 10,286 | **11,314** | 79,200 | 48 % | 14,503 | - |
| Medical Clinic | 5 | 600 | 45 | 27,000 | 27,500 | **27,000** | rate | 16,000 | **11,000** | 77,000 | 59 % | 15,960 | - |
| Trading House | 1 | 120 | 50 | 6,000 | 6,000 | **6,000** | cap | 1,143 | **4,857** | 34,000 | 19 % | 5,211 | - |
| Trading House | 2 | 240 | 50 | 12,000 | 12,000 | **12,000** | cap | 2,857 | **9,143** | 64,000 | 24 % | 10,029 | - |
| Trading House | 3 | 360 | 50 | 18,000 | 18,000 | **18,000** | cap | 6,000 | **12,000** | 84,000 | 33 % | 13,860 | - |
| Trading House | 4 | 480 | 50 | 24,000 | 24,000 | **24,000** | cap | 10,714 | **13,286** | 93,000 | 45 % | 16,607 | - |
| Trading House | 5 | 600 | 50 | 30,000 | 30,000 | **30,000** | cap | 17,143 | **12,857** | 90,000 | 57 % | 18,171 | - |
| Casino | 1 | 144 | 40 | 5,760 | 6,000 | **5,760** | rate | 1,143 | **4,617** | 32,320 | 20 % | 4,971 | - |
| Casino | 2 | 288 | 40 | 11,520 | 12,000 | **11,520** | rate | 2,857 | **8,663** | 60,640 | 25 % | 9,549 | - |
| Casino | 3 | 432 | 40 | 17,280 | 18,000 | **17,280** | rate | 6,000 | **11,280** | 78,960 | 35 % | 13,140 | - |
| Casino | 4 | 576 | 40 | 23,040 | 24,000 | **23,040** | rate | 10,714 | **12,326** | 86,280 | 47 % | 15,647 | - |
| Casino | 5 | 720 | 40 | 28,800 | 30,000 | **28,800** | rate | 17,143 | **11,657** | 81,600 | 60 % | 16,971 | - |
| Mercenary Company | 1 | 12 | 500 | 6,000 | 6,000 | **6,000** | cap | 1,143 | **4,857** | 34,000 | 19 % | 5,211 | - |
| Mercenary Company | 2 | 24 | 500 | 12,000 | 12,000 | **12,000** | cap | 2,857 | **9,143** | 64,000 | 24 % | 10,029 | - |
| Mercenary Company | 3 | 36 | 500 | 18,000 | 18,000 | **18,000** | cap | 6,000 | **12,000** | 84,000 | 33 % | 13,860 | - |
| Mercenary Company | 4 | 48 | 500 | 24,000 | 24,000 | **24,000** | cap | 10,714 | **13,286** | 93,000 | 45 % | 16,607 | - |
| Mercenary Company | 5 | 60 | 500 | 30,000 | 30,000 | **30,000** | cap | 17,143 | **12,857** | 90,000 | 57 % | 18,171 | - |
| Bounty Hunters' Guild | 1 | 7.992 | 750 | 5,994 | 6,000 | **5,994** | rate | 1,143 | **4,851** | 33,958 | 19 % | 5,205 | - |
| Bounty Hunters' Guild | 2 | 16.008 | 750 | 12,006 | 12,000 | **12,000** | cap | 2,857 | **9,143** | 64,000 | 24 % | 10,029 | - |
| Bounty Hunters' Guild | 3 | 24 | 750 | 18,000 | 18,000 | **18,000** | cap | 6,000 | **12,000** | 84,000 | 33 % | 13,860 | - |
| Bounty Hunters' Guild | 4 | 31.992 | 750 | 23,994 | 24,000 | **23,994** | rate | 10,714 | **13,280** | 92,958 | 45 % | 16,601 | - |
| Bounty Hunters' Guild | 5 | 40.008 | 750 | 30,006 | 30,000 | **30,000** | cap | 17,143 | **12,857** | 90,000 | 57 % | 18,171 | - |
| Hunters' Guild | 1 | 24 | 200 | 4,800 | 4,800 | **4,800** | cap | 1,143 | **3,657** | 25,600 | 24 % | 4,011 | 2,880 |
| Hunters' Guild | 2 | 48 | 200 | 9,600 | 9,600 | **9,600** | cap | 2,857 | **6,743** | 47,200 | 30 % | 7,629 | 5,760 |
| Hunters' Guild | 3 | 72 | 200 | 14,400 | 14,400 | **14,400** | cap | 6,000 | **8,400** | 58,800 | 42 % | 10,260 | 8,640 |
| Hunters' Guild | 4 | 96 | 200 | 19,200 | 19,200 | **19,200** | cap | 10,714 | **8,486** | 59,400 | 56 % | 11,807 | 11,520 |
| Hunters' Guild | 5 | 120 | 200 | 24,000 | 24,000 | **24,000** | cap | 17,143 | **6,857** | 48,000 | 71 % | 12,171 | 14,400 |
| Smugglers' Guild | 1 | 6 | 1000 | 6,000 | 6,000 | **6,000** | cap | 1,143 | **4,857** | 34,000 | 19 % | 5,211 | - |
| Smugglers' Guild | 2 | 12 | 1000 | 12,000 | 12,000 | **12,000** | cap | 2,857 | **9,143** | 64,000 | 24 % | 10,029 | - |
| Smugglers' Guild | 3 | 18 | 1000 | 18,000 | 18,000 | **18,000** | cap | 6,000 | **12,000** | 84,000 | 33 % | 13,860 | - |
| Smugglers' Guild | 4 | 24 | 1000 | 24,000 | 24,000 | **24,000** | cap | 10,714 | **13,286** | 93,000 | 45 % | 16,607 | - |
| Smugglers' Guild | 5 | 30 | 1000 | 30,000 | 30,000 | **30,000** | cap | 17,143 | **12,857** | 90,000 | 57 % | 18,171 | - |
| Space Trading Company | 1 | 4.8 | 1250 | 6,000 | 6,000 | **6,000** | cap | 1,143 | **4,857** | 34,000 | 19 % | 5,211 | - |
| Space Trading Company | 2 | 9.6 | 1250 | 12,000 | 12,000 | **12,000** | cap | 2,857 | **9,143** | 64,000 | 24 % | 10,029 | - |
| Space Trading Company | 3 | 14.4 | 1250 | 18,000 | 18,000 | **18,000** | cap | 6,000 | **12,000** | 84,000 | 33 % | 13,860 | - |
| Space Trading Company | 4 | 19.2 | 1250 | 24,000 | 24,000 | **24,000** | cap | 10,714 | **13,286** | 93,000 | 45 % | 16,607 | - |
| Space Trading Company | 5 | 24 | 1250 | 30,000 | 30,000 | **30,000** | cap | 17,143 | **12,857** | 90,000 | 57 % | 18,171 | - |
| Creature Ranch | 1 | 36 | 150 | 5,400 | 5,000 | **5,000** | cap | 1,143 | **3,857** | 27,000 | 23 % | 4,211 | 3,600 |
| Creature Ranch | 2 | 72 | 150 | 10,800 | 10,000 | **10,000** | cap | 2,857 | **7,143** | 50,000 | 29 % | 8,029 | 7,200 |
| Creature Ranch | 3 | 108 | 150 | 16,200 | 15,000 | **15,000** | cap | 6,000 | **9,000** | 63,000 | 40 % | 10,860 | 10,800 |
| Creature Ranch | 4 | 144 | 150 | 21,600 | 20,000 | **20,000** | cap | 10,714 | **9,286** | 65,000 | 54 % | 12,607 | 14,400 |
| Creature Ranch | 5 | 180 | 150 | 27,000 | 25,000 | **25,000** | cap | 17,143 | **7,857** | 55,000 | 69 % | 13,171 | 18,000 |
| Farm | 1 | 96 | 40 | 3,840 | 4,000 | **3,840** | rate | 1,143 | **2,697** | 18,880 | 30 % | 3,051 | 4,800 |
| Farm | 2 | 192 | 40 | 7,680 | 8,000 | **7,680** | rate | 2,857 | **4,823** | 33,760 | 37 % | 5,709 | 9,600 |
| Farm | 3 | 288 | 40 | 11,520 | 12,000 | **11,520** | rate | 6,000 | **5,520** | 38,640 | 52 % | 7,380 | 14,400 |
| Farm | 4 | 384 | 40 | 15,360 | 16,000 | **15,360** | rate | 10,714 | **4,646** | 32,520 | 70 % | 7,967 | 19,200 |
| Farm | 5 | 480 | 40 | 19,200 | 20,000 | **19,200** | rate | 17,143 | **2,057** | 14,400 | 89 % | 7,371 | 24,000 |
| Property Company | 1 | 96 | 60 | 5,760 | 5,500 | **5,500** | cap | 1,143 | **4,357** | 30,500 | 21 % | 4,711 | - |
| Property Company | 2 | 192 | 60 | 11,520 | 11,000 | **11,000** | cap | 2,857 | **8,143** | 57,000 | 26 % | 9,029 | - |
| Property Company | 3 | 288 | 60 | 17,280 | 16,500 | **16,500** | cap | 6,000 | **10,500** | 73,500 | 36 % | 12,360 | - |
| Property Company | 4 | 384 | 60 | 23,040 | 22,000 | **22,000** | cap | 10,714 | **11,286** | 79,000 | 49 % | 14,607 | - |
| Property Company | 5 | 480 | 60 | 28,800 | 27,500 | **27,500** | cap | 17,143 | **10,357** | 72,500 | 62 % | 15,671 | - |

### Progression: milestones, tier costs, payback (no bonuses, no Prestige)

Each step: cost / days to fill its milestones / days for the treasury to save the cost / days until the higher net repays it.

| Type | Buy-in | Days to repay buy-in at tier I | I->II | II->III | III->IV | IV->V | Days founding -> tier V | Tier costs total | Net/day IV vs V |
|---|---|---|---|---|---|---|---|---|---|
| Cantina and Casino | 25,000 | 4 | 75,000 / 1 d / 13 d / 15 d | 200,000 / 3 d / 19 d / 41 d | 500,000 / 7 d / 33 d / 282 d | 1,200,000 / 13 d / 70 d / 3477 d | 135 | 1,975,000 | 17,095 / 17,440 |
| Entertainment Troupe | 25,000 | 5 | 60,000 / 1 d / 13 d / 15 d | 170,000 / 4 d / 20 d / 65 d | 420,000 / 9 d / 37 d / 402 d | 1,000,000 / 16 d / 81 d / never | 151 | 1,650,000 | 12,326 / 11,657 |
| Medical Clinic | 25,000 | 6 | 60,000 / 1 d / 14 d / 16 d | 160,000 / 4 d / 20 d / 63 d | 400,000 / 8 d / 38 d / 483 d | 1,000,000 / 17 d / 88 d / never | 161 | 1,620,000 | 11,314 / 11,000 |
| Trading House | 25,000 | 5 | 60,000 / 2 d / 12 d / 14 d | 170,000 / 5 d / 19 d / 60 d | 420,000 / 11 d / 35 d / 327 d | 1,000,000 / 20 d / 75 d / never | 141 | 1,650,000 | 13,286 / 12,857 |
| Casino | 25,000 | 5 | 60,000 / 2 d / 13 d / 15 d | 170,000 / 5 d / 20 d / 65 d | 420,000 / 12 d / 37 d / 402 d | 1,000,000 / 21 d / 81 d / never | 151 | 1,650,000 | 12,326 / 11,657 |
| Mercenary Company | 25,000 | 5 | 60,000 / 2 d / 12 d / 14 d | 170,000 / 5 d / 19 d / 60 d | 420,000 / 11 d / 35 d / 327 d | 1,000,000 / 20 d / 75 d / never | 141 | 1,650,000 | 13,286 / 12,857 |
| Bounty Hunters' Guild | 25,000 | 5 | 60,000 / 2 d / 12 d / 14 d | 170,000 / 5 d / 19 d / 60 d | 420,000 / 12 d / 35 d / 328 d | 1,000,000 / 21 d / 75 d / never | 141 | 1,650,000 | 13,280 / 12,857 |
| Hunters' Guild | 75,000 | 21 | 60,000 / 1 d / 16 d / 19 d | 170,000 / 2 d / 25 d / 103 d | 420,000 / 6 d / 50 d / 4900 d | 1,000,000 / 10 d / 118 d / never | 209 | 1,650,000 | 8,486 / 6,857 |
| Smugglers' Guild | 25,000 | 5 | 60,000 / 2 d / 12 d / 14 d | 170,000 / 5 d / 19 d / 60 d | 420,000 / 11 d / 35 d / 327 d | 1,000,000 / 20 d / 75 d / never | 141 | 1,650,000 | 13,286 / 12,857 |
| Space Trading Company | 25,000 | 5 | 60,000 / 2 d / 12 d / 14 d | 170,000 / 5 d / 19 d / 60 d | 420,000 / 11 d / 35 d / 327 d | 1,000,000 / 20 d / 75 d / never | 141 | 1,650,000 | 13,286 / 12,857 |
| Creature Ranch | 75,000 | 19 | 60,000 / 1 d / 16 d / 18 d | 170,000 / 2 d / 24 d / 92 d | 420,000 / 6 d / 47 d / 1470 d | 1,000,000 / 10 d / 108 d / never | 194 | 1,650,000 | 9,286 / 7,857 |
| Farm | 75,000 | 28 | 60,000 / 1 d / 22 d / 28 d | 170,000 / 3 d / 35 d / 244 d | 420,000 / 7 d / 76 d / never | 1,000,000 / 12 d / 215 d / never | 349 | 1,650,000 | 4,646 / 2,057 |
| Property Company | 25,000 | 6 | 60,000 / 2 d / 14 d / 16 d | 170,000 / 6 d / 21 d / 72 d | 420,000 / 14 d / 40 d / 535 d | 1,000,000 / 25 d / 89 d / never | 163 | 1,650,000 | 11,286 / 10,357 |

### Best stacking at tier V (Capacity 5, Efficiency 5, links +25 %, staff +25 %, landmark where the type has one)

| Type | Bonus factor | Created/day | Upkeep/day (base x0.6 + wages + landmark) | **Net/day** | One-time sinks to get there | Days to repay them |
|---|---|---|---|---|---|---|
| Cantina and Casino | x3.00 | 112,320 | 17,500 | **94,820** | 6,820,000 | 72 |
| Entertainment Troupe | x2.85 | 82,080 | 14,286 | **67,794** | 5,995,000 | 88 |
| Medical Clinic | x2.25 | 60,750 | 10,814 | **49,936** | 4,965,000 | 99 |
| Trading House | x3.00 | 90,000 | 15,643 | **74,357** | 6,495,000 | 87 |
| Casino | x3.00 | 86,400 | 15,857 | **70,543** | 6,495,000 | 92 |
| Mercenary Company | x2.25 | 67,500 | 11,571 | **55,929** | 4,995,000 | 89 |
| Bounty Hunters' Guild | x2.25 | 67,500 | 11,571 | **55,929** | 4,995,000 | 89 |
| Hunters' Guild | x2.25 | 54,000 | 11,571 | **42,429** | 5,045,000 | 119 |
| Smugglers' Guild | x3.00 | 90,000 | 15,857 | **74,143** | 6,495,000 | 88 |
| Space Trading Company | x2.98 | 89,550 | 15,771 | **73,779** | 6,495,000 | 88 |
| Creature Ranch | x2.25 | 56,250 | 11,214 | **45,036** | 5,045,000 | 112 |
| Farm | x2.25 | 43,200 | 11,143 | **32,057** | 5,045,000 | 157 |
| Property Company | x2.23 | 61,462 | 11,486 | **49,977** | 4,995,000 | 100 |

Top three nets/day: Cantina and Casino 94,820, Trading House 74,357, Smugglers' Guild 74,143

### Year one (no bonuses): what share leaves

A new business founded on day 0 tiers up as soon as its milestones are met and its treasury holds the cost. Licence
(+ depot) + upkeep + tier costs are counted as removed. Model: `year.py` (kept with `model.py`, section 7).

| Type | Rule | Created yr 1 | Removed yr 1 (licence + upkeep + tier costs) | Removed / created | Net yr 1 | Tier on day 365 |
|---|---|---|---|---|---|---|
| Cantina and Casino | running / pending | 11,775,712 | 7,803,571 | 66 % | 3,972,141 | 5 |
| Cantina and Casino | live, 31 % down | 12,001,816 | 6,137,043 | 51 % | 5,864,773 | 5 |
| Entertainment Troupe | running / pending | 8,968,320 | 6,499,000 | 72 % | 2,469,320 | 5 |
| Entertainment Troupe | live, 31 % down | 9,164,160 | 5,141,560 | 56 % | 4,022,600 | 5 |
| Medical Clinic | running / pending | 8,316,000 | 6,099,857 | 73 % | 2,216,143 | 5 |
| Medical Clinic | live, 31 % down | 8,532,000 | 4,861,583 | 57 % | 3,670,417 | 5 |
| Trading House | running / pending | 9,426,000 | 6,580,571 | 70 % | 2,845,429 | 5 |
| Trading House | live, 31 % down | 9,624,000 | 5,187,889 | 54 % | 4,436,111 | 5 |
| Casino | running / pending | 8,968,320 | 6,499,000 | 72 % | 2,469,320 | 5 |
| Casino | live, 31 % down | 9,164,160 | 5,141,560 | 56 % | 4,022,600 | 5 |
| Mercenary Company | running / pending | 9,426,000 | 6,580,571 | 70 % | 2,845,429 | 5 |
| Mercenary Company | live, 31 % down | 9,624,000 | 5,187,889 | 54 % | 4,436,111 | 5 |
| Bounty Hunters' Guild | running / pending | 9,425,472 | 6,580,571 | 70 % | 2,844,901 | 5 |
| Bounty Hunters' Guild | live, 31 % down | 9,623,568 | 5,187,889 | 54 % | 4,435,679 | 5 |
| Hunters' Guild | running / pending | 7,027,200 | 6,037,286 | 86 % | 989,914 | 5 |
| Hunters' Guild | live, 31 % down | 7,339,200 | 4,957,847 | 68 % | 2,381,353 | 5 |
| Smugglers' Guild | running / pending | 9,426,000 | 6,580,571 | 70 % | 2,845,429 | 5 |
| Smugglers' Guild | live, 31 % down | 9,624,000 | 5,187,889 | 54 % | 4,436,111 | 5 |
| Space Trading Company | running / pending | 9,426,000 | 6,580,571 | 70 % | 2,845,429 | 5 |
| Space Trading Company | live, 31 % down | 9,624,000 | 5,187,889 | 54 % | 4,436,111 | 5 |
| Creature Ranch | running / pending | 7,435,000 | 6,165,286 | 83 % | 1,269,714 | 5 |
| Creature Ranch | live, 31 % down | 7,725,000 | 5,019,553 | 65 % | 2,705,447 | 5 |
| Farm | running / pending | 4,838,400 | 4,878,714 | 101 % | -40,314 | 5 |
| Farm | live, 31 % down | 5,433,600 | 4,528,766 | 83 % | 904,834 | 5 |
| Property Company | running / pending | 8,453,500 | 6,390,286 | 76 % | 2,063,214 | 5 |
| Property Company | live, 31 % down | 8,684,500 | 5,094,147 | 59 % | 3,590,353 | 5 |

### Stacking: per character and per account

Assumptions for the table above: tier V, Capacity 5 (×1.5 customers and cap), Efficiency 5 (base upkeep ×0.6), links
at the +25 % ceiling (one level-5 link of a +5 % pair already reaches it), staff at the +25 % ceiling (5 workers of
a +5 % role; Space Trading and Property only have the +4 % clerk, so 6 give +24 %), and the type's best landmark
(+50 % at 30,000 a week, or +40 % / 20,000 for the Theater). The factor multiplies both customers and the daily cap
(BM 2237, 2258), so a cap-bound type triples its cap. "One-time sinks" = licence (+ depot) + all tier costs +
Efficiency 1–5 + Capacity 1–5 + the landmark buy-in. Prestige is left out: it creates and removes no credits.

**Per character** (types.lua 43; checked at BM 472 and 582): at most 3 businesses. The best trio is a Cantina at
Chalmun's, a Casino at the Lucky Despot and a Troupe at the Theater, linked as a triangle (5 %, 5 %, 4 % pairs). Net
**≈ 233,000 a day**: 280,800 created against 47,600 upkeep. That is 1.6 M a week from one character.

**Per account**: the limit counts characters, not accounts. With 10 characters per account (taken from an earlier project note, not checked
in this server's config for this report), one player can run **30** businesses. Partners and guild ownership let one character deposit into, tier up, upgrade, staff and link
all of them (BM 3047-3063, 3115-3134); each alt only has to log in to withdraw. The 7 landmarks are one business each
server-wide. That gives about 575,000-600,000 a day from the 7 landmark businesses plus 23 stacked Cantinas without a
landmark at ≈ 71,000 each: **≈ 2.2 M a day net**. For comparison, the simulated bazaar buyer pays at most 1 M per
account a day (AMI 1627). This needs 30 qualifying HQ buildings, each owned by the business's owner (BM 2184), within
each character's lot limit.

Under the live rule, a stacked business pays only 69 % of its upkeep at the observed downtime: for example the Trading
House stacked nets 79,200 instead of 74,400.

## 3. Ledger check

**Live, read-only** (`swg business check --live`: ok; `swg business ledger --days 400`): `economy-ledger.jsonl` has
14 lines, all from the 2026-12-13 06:49-06:52 test runs. Created 20,735, destroyed 71,428, transferred 289,307. No
business line has been written since v4 went live at 17:04. Live has 1 registered business, a tier I Mining Company
with no upkeep, so its passes write nothing. There is no real day on live to compare yet.

**Sandbox `claude-econ`** (restore of `20261218-170749-post-bizv4` = live build and data, slot 2, `--as claude`):
scenario `DevKit/state/claude-econ/trading-house-day.json` (the committed `business/trading-house-income` plus one
step) **PASS 14/14**, run `20261218-181255`. Sandbox removed afterwards.

| `/server business simulate` | Pass result | Formula | Ledger line |
|---|---|---|---|
| 24 h running | 120 shoppers, earned 4,878, upkeep 1,142/1,142 | 5 × 24 = 120; 120 × 50 × 0.813 (one jitter draw for the whole day; 24 real passes average about 1.0); 8,000 × 86,400 / 604,800 = 1,142.857 → 1,142, carry 857 milli | `business_income` 4,878; `business_upkeep` 1,142 |
| 1 h running + 24 h down | income time 1,500 min, 125 shoppers, earned 6,250 (cap), upkeep 48/48 | allowed = 6,000 × 90,000 / 86,400 = 6,250; upkeep 8,000 × 3,600 / 604,800 + carry 857 = 48.476 → 48. **Live rule: 24 h of income, upkeep for 1 h only** | `business_income` 6,250; `business_upkeep` 48 |
| 72 h down | income time 2,880 min, 240 shoppers, earned 12,000 (2 caps), upkeep 0/0 | 48 h × 5 = 240; 2 × 6,000. **Two days of income, nothing removed** | `business_income` 12,000 only |
| withdraw, then 200 h | upkeep 0/9,524 (debt), earned 0 | 8,000 × 720,000 / 604,800 + carry = 9,524 | none: debt writes no line, and closing dropped it |

Ledger totals for the run: created 23,128 (= 4,878 + 6,250 + 12,000), destroyed 1,190 (= 1,142 + 48), deposit 20,000
and withdraw 41,938 as transfers. These match the formulas to the credit **for the Trading House only**: customer
income, the daily cap, upkeep proration, the 48 h catch-up and debt. Not run in this sandbox: the gambling term
(Casino, Cantina), production, supply payments, staff wages, landmarks, city tax and the stacking factor. Those numbers
rest on code reading and on the v4 tests listed in ISSUES SWG-128. The pending rule
was not run here. The goal 11 session tests it in its own sandbox `claude-offline` (for example
`business/casino-income` 13/0 at 18:06 with the edited scenarios). Its result is the evidence for that rule.

## 4. Exploits and gaps

| ID | What | Found | Size | State |
|---|---|---|---|---|
| **SWG-135** | **Income without the matching upkeep (live rule).** Every stop up to 48 h earns full income and removes nothing. With the server up 2 h a day, a business pays 8 % of its upkeep. At the observed 31 % downtime it pays 69 % | Sandbox: 72 h down → 12,000 created, 0 removed | Tier V Trading House: 18,171 a day net instead of 12,857 (+41 %); up 2 h a day: 28,571 (+122 %) | Fix written: goal 11 decision 1 (`claude-offline`, not deployed). Close when it is live |
| **SWG-136** | **The per-character limit doesn't limit a player.** 10 characters × 3 = 30 businesses per account. Partners and guild run them all from one character; links between them count as "yours" (BM 3115-3134) | Code reading | Up to ≈ 2.2 M a day net per account, stacked | Owner decision (Q3) |
| **SWG-137** | **The first pass after a boot misses links to businesses that haven't passed yet.** Snapshots exist only in memory and are filled pass by pass, so the 48 h catch-up loses its link bonus and supply in registry order | Code reading (BM 2194, 3173-3178, 3491-3500) | Costs the player up to the link bonus (≤ 25 %) of a catch-up; a loss, not a gain | Lane: businesses. After decision 1 lands in BM |
| **SWG-138** | **A business treasury moves credits between characters without the bank fee.** A partner or guild member deposits cash, and the owner withdraws later (no need to be online together). That skips the 5 % (Standard) transfer surcharge, a banking v1 sink | Code reading (BM 1015-1074) | 5 % of whatever is moved | Owner decision (low priority) |
| SWG-133 (existing) | One more path: a catch-up pass covering more than 24 h ignores what was earned that UTC day (Math 118-119). With real time that needs ≥ 24 h of stop, so a new UTC day, unless the clock went back | Sandbox: 3 passes in one real day created 3.85 caps (GM simulate) | As SWG-133 | History line added there |

Checked and **not** exploitable:
- **Endless loop between your own linked businesses: none.** The 4 supply pairs run one way (Farm → Cantina, Farm →
  Ranch, Ranch → Cantina, Mining → Space Trading; types.lua 587-594), and no pair runs back, so credits can't cycle.
  Supply payments are transfers, refunded for anything not delivered (BM 3583-3620). They feed `units_supplied` /
  `supply_sold` / `supply_bought`, which no milestone uses, never `credits_earned`. Linking to itself or twice is
  refused (BM 3315).
- **Partners and guild past the limit:** partners and officers can't withdraw (BM 1015-1074, owner only). A
  business doesn't count toward a partner's limit, but nothing it earns reaches the partner. The real way past the
  limit is alts (SWG-136).
- **Resources from nothing sold for credits:** raw resource stacks aren't in the simulated buyer's pool (AMI
  1474-1490), so the only credit path is (a) supply sales between your own businesses, which are transfers, or (b)
  crafting them into pool items (food, components), which goes through the buyer's existing limits (1 M per account
  a day, 5 per template a day). There is no new credit source here. The indirect gain: a supply link turns free crops
  into a bonus. At level 5, Farm → Cantina costs the Cantina 3,600 a day (paid to its own farm) and 1,200 units, and
  gives it +25 %, about 9,400 created a day at tier V. Bounded by the link ceiling.
- **Income ahead of upkeep:** within one pass upkeep is charged first, and income, production and supply need the
  debt to be 0 (BM 2214-2241, 2301, 3483). Upkeep can't be skipped while running.
- Debt dropped at close (BM 1434-1499): a business in debt earned nothing during the debt, so nothing is gained. The
  write-off isn't in the ledger, though (suggestion S6).

## 5. Verdict on "every new source of credits gets a matching sink"

**Partly met.**

1. **In kind, yes, except one.** Every created credit has a ledger line, and every income type carries its own sinks:
   upkeep, wages, tier costs, upgrades and landmarks. Upkeep is charged before income, so income can't run ahead of
   it. **The exception is the live downtime catch-up (SWG-135):** up to 48 h of income per stop with no sink at all.
   It closes when goal 11 decision 1 deploys.
2. **In size, no.** Every income type at every tier is a net source:
   - Unstacked, upkeep removes 19-60 % of what a business creates (Hunters' Guild and Ranch tier V up to 71 %,
     Farm tier V 89 %).
   - Over year one, counting the licence and tier costs, 66-86 % leaves under the pending rule (Farm 101 %) and
     51-68 % under the live rule.
   - **Fully stacked, only 16-26 % leaves.** Capacity, links, staff and a landmark multiply income ×2.25-3.0, while
     Efficiency cuts base upkeep 40 % and so offsets the wages and landmark upkeep. The more a player invests, the
     weaker the sink: the opposite of a matching sink.
   - The one-time sinks (≈ 5-7 M per fully built business) are repaid in 72-157 days.
3. **Transfers don't remove anything.** City tax lands in a treasury the mayor (on a solo server, the same player)
   can draw 10,000-50,000 a day from (CMI 532-597). It is a sink only as far as it pays city maintenance the player
   would otherwise pay. Supply payments circulate between your own treasuries.
4. **Resources from nothing** (Farm 4,800-24,000 units a day, Ranch 3,600-18,000, Hunters' Guild 2,880-14,400 by tier,
   up to ×2.25 stacked) open no direct credit path. They are a resource faucet like harvesters, without the power or
   maintenance a harvester needs.
5. Side finding for tuning: **tier IV → V lowers the net for 12 of the 13 income types** (it rises only for the
   Cantina, by 345 a day). The 1,000,000 step is never repaid. Farm tier V nets 2,057 a day, Hunters' Guild 6,857.

Whether a business may be a net source at all is the owner's call (Q1). Businesses are the reward for building a
company on a solo server. If they are, the principle is better read as "every source is capped and visibly
accounted for", and today's daily caps do that, except that stacking triples them.

## 6. Tuning suggestions (all **(suggested)**; the numbers are placeholders the owner said to tune)

| # | Suggestion | Effect with today's numbers |
|---|---|---|
| S1 | Deploy goal 11 decision 1 (pending rule) | Closes SWG-135. Tier V Trading House back to 12,857 a day at any downtime; a stacked one to 74,400 |
| S2 | Let bonuses (links, staff, landmark) raise customers but **not** the daily cap; Capacity alone raises the cap | Cap-bound types stacked: Trading House tier V 45,000 created → 29,400 net instead of 74,400. Rate-bound types still gain up to their cap (Cantina tier V stacked: 90,000 → 72,500) |
| S3 | Or scale base upkeep with the whole factor C (Capacity included) | A stacked tier V Trading House keeps ≈ 60 % of what it creates instead of ≈ 83 % (36,200 a day upkeep against 90,000) |
| S4 | Fix the tier V trap: tier V customers and cap +20 % (Trading House 25 → 30 an hour, 30,000 → 36,000; the cap alone does nothing, the rate is the limit) **or** tier V upkeep 120,000 → 95,000 | Trading House: V nets 18,857 (or 16,429) against IV's 13,286, so the 1 M step pays back in 180 (or 318) days instead of never |
| S5 | A per-account limit beside the per-character one (for example 3-6 per account), or businesses of alts count toward the same limit | Closes SWG-136. Caps a player at 6 × ≈ 75,000 a day stacked instead of 2.2 M |
| S6 | Put the missing flows in `economy-ledger.jsonl`: licence purchase (25,000 destroyed), debt written off at close, city treasury deposits, withdrawals and maintenance | `swg business ledger` then shows every flow (10 and 14 in section 1) |
| S7 | City tax: destroy part of it (for example 5 % → 10 % with half destroyed as "city fees"), or exclude business tax from mayor withdrawals | Makes the tax a real sink. Today it comes back to a mayor who is also the owner |
| S8 | Wages that scale with tier (wage × tier) | A Shopkeeper (+5 %) at tier V brings 1,500 a day and costs 214 today; at ×5 it costs 1,071, a real decision |
| S9 | Farm: upkeep at 70 % of the others (tier V 84,000 a week). Raising `spendPerPatron` alone hits the cap: 50 gives 20,000, not 24,000 | Farm tier V net 2,057 → 7,200 a day. Today it ends year one at −40,000 under the pending rule |
| S10 | Pending rule, `canPayCatchUp`: **owner's rule, 2026-12-18** ("catch up nothing"): a business that is overdue, or can't pay the catch-up upkeep from the treasury it already has, catches up nothing and pays only for running time. The treasury is checked before this pass's income on purpose. Alternative, which reverses an owner decision and so needs the owner's OK: also count this pass's income | Tradeoff: a business with a nearly empty treasury loses its whole catch-up, even when that catch-up would have paid for itself. The rule is stricter, but a stop can never earn without paying |
| S11 | SWG-137: build every business's snapshot before the first pass after a boot (in the startup task at BM 1792-1815) | The catch-up gets its links in any registry order |

## 7. Reproduce

- Model: `docs/economy/business_v4_model.py <path to business_types.lua> [--year]` prints the tables in section 2
  (regex reader, not a Lua parser: check the type count if the file's layout changes). Assumptions are at the top
  (licence, depot, downtime share 31 %).
- Live: `swg business check --live`, `swg business ledger --days N` (read-only).
- Sandbox: `swg backup restore <backup> --name <you>-econ --slot <free>`; `swg test run
  DevKit/state/claude-econ/trading-house-day.json --sandbox <name> --as <you>`; then `swg business ledger --sandbox <name>`.

## 8. Owner questions (also in OVERNIGHT-NOTES.md)

- **Q1** May a business be a net credit source (the reward for building it), with the sink rule read as "capped and
  visibly accounted for"? Or should a business roughly pay for itself, and if so at what share removed: 50 %, 75 %?
- **Q2** Tier V nets less than tier IV for 12 of the 13 income types. Is tier V meant as prestige, or should it pay
  (S4)?
- **Q3** The business limit: per character (3, so 30 per account with alts) or per account (S5, SWG-136)?
- **Q4** Stacking multiplies income up to ×3 while upkeep stays about the same. Keep it, have bonuses raise customers
  but not the cap (S2), or scale upkeep with the bonuses (S3)?
- **Q5** City tax: leave it a transfer to the city (the mayor can take it back), or make part of it a sink (S7)?
