# Economy accounting, loop 1: the simulated bazaar (GOALS.md goal 16)

Status: **written from the code (2026-12-07); daily limits saved, ledger added and one end-to-end simulated purchase
checked in a sandbox (2026-12-09, Claude, not live yet)**. Code: commit 8edb91c64e,
`MMOCoreORB/src/server/zone/managers/auction/AuctionManagerImplementation.cpp` (AMI below; line numbers as of
0e37e938bc). Goal 16's first milestone asks for one complete loop with its inputs, outputs, transfers, credit
source and sink, and its restart behaviour. This is that loop.

## The loop

```
             player lists an item (fee: SALESFEE)                         player buys a system listing
 player ───────────────────────────────────────────► bazaar  ◄──────────────────────────────────── player
   ▲                                                  │  ▲                                              │
   │ NEW credits to the seller's bank (source)        │  │ fresh item or resource stack (item source)  │ credits
   │ mail from "Galactic Market"                      │  │ refilled to 6,000 listings                   │ DESTROYED
   └──────────── simulated buyer (hourly) ◄───────────┘  └──────── system seller (start + hourly)        ▼ (sink)
                 item DESTROYED (item sink)
```

| Flow | Credits | Items | Where |
|---|---|---|---|
| Simulated buyer buys a player listing | **Created** (seller's bank, no tax, no fee) | Destroyed with the listing | AMI ~1550, ~1608 |
| Player buys a system listing | **Destroyed** (taken from the buyer's bank, nobody receives them) | Created fresh from the pool, or a 10,000-unit resource stack | AMI ~2052-2054, ~1775-1880, ~1700-1767 |
| Player buys a player listing | Transfer buyer -> seller, minus city tax | Moves | stock path, AMI ~2095-2160 |
| Player lists an item | Listing fee destroyed | | stock, AMI ~800-805 |

## Simulated buyer rules

- Runs hourly with the auction check, first pass about 60 minutes after boot; never at startup.
- Buys only player listings: instant sale, price 1-250,000, listed at least 2 hours ago, seller's account known,
  and the item's template must be in the simulated pool. The allowed price is the pool's maximum (times uses x 80%
  for stacks).
- Chance per pass by age: 3% (<6 h), 8% (6 h), 15% (1 day), 25% (3 days); doubled when the price is at most half
  the allowed price; capped at 50%.
- Limits per UTC day: 10,000,000 in all; 1,000,000 per seller account; 5 of one template; per category (weapons
  and armour 3M, components/schematics/tools 2.5M, consumables 1.5M, misc 2M) plus a 1M shared reserve; at most 4
  listings per account per pass.

## Restart and retry behaviour (the part goal 16 cares about)

1. **The daily limits were not saved (fixed 2026-12-09, sandbox-tested, not live).** The counters are fields on the
   AuctionManager, which is created fresh at every boot, so all of them started at 0 after a restart and each
   restart reopened the full 10M (and 1M per account) for the rest of that UTC day. Now they are saved, see
   "Changes 2026-12-09" below.
2. **Double payment race, fixed in 0e37e938bc (not yet deployed):** the buyer released the listing's lock before
   paying and only deleted the listing afterwards, while it was still "for sale". A player buying it in that window
   paid the seller too, and then lost the item when the buyer deleted it. Now the buyer marks the listing SOLD
   while it holds the lock, and the player's instant buy rechecks under its own lock.
3. **Crash between paying and deleting:** credits and listing state are both saved by the periodic save, so a
   crash normally loses both together. Nothing marks a listing as paid in the database, so this relies on the save
   being consistent; with the fix above the listing is SOLD in memory before the payment.
4. **No transaction log** for simulated purchases (fixed 2026-12-09 with `log/economy-ledger.jsonl`, below). Before
   that the only record was the always-on log line
   `Simulated market buyer purchased player listing: seller= account= ... price= spentToday=` and the hourly
   `Simulated market buyer pass: evaluated= purchased= spentToday= dailyBudget=`. Player purchases of system
   listings are logged as `INSTANTBUY`.
5. System listings are saved (`auctionitems` database) and survive restarts; the refill tops them up to 6,000 at
   start (and 120 s later, then hourly), at most 250 per call, up to 300 resource stacks.

## Changes 2026-12-09 (Claude; built and tested in sandbox `bazaar`, not live)

All in the Solo checkout, one local commit (see the git log for "economy ledger"):

- **Daily limits survive a restart.** `SimulatedMarketLedger.h` (new) turns the buyer's counters (day, total,
  four categories, reserve, per-account spend, per-template count) into one line of text. The AuctionManager stores
  it as the questdata status `solo:simulatedBuyerDaily` (`DirectorManager::setQuestStatus`) after every purchase and
  every daily reset, and loads it in `initialize()`. questdata is BerkeleyDB, written by the same periodic save as
  the credits the buyer paid, so a crash loses both together and a backup holds both. Damaged text is ignored with
  a warning (the day then starts from 0, as before). Log line at boot: `Simulated market buyer daily state loaded:
  day= spentToday= reserveSpent= accounts= templates=`.
- **Ledger of credit sources and sinks**: `bin/log/economy-ledger.jsonl`, one JSON line per event, append only,
  never rotated (Core3's `TransactionLog` is off on live and would log everything). Fields: `time, flow,
  creditsCreated, creditsDestroyed, character, account, object, templateCRC, item, itemFate, buyerSpentToday`.
  - `buyer_purchase`: the simulated buyer paid a player (credits **created**), item `destroyed`.
  - `system_sale`: a player bought a system listing (credits **destroyed**), item (made by the system seller)
    `to_player`.
  Not in it yet: listing fees (a small sink, stock code) and expired system listings (items only).
- **Listing time set at listing.** Player listings got `listingCreatedTime` only from the next hourly check's
  backfill, so the buyer waited 2 h after that check (2-3 h) instead of 2 h after listing. `createVendorItem` now
  sets it when the item is listed (or relisted).
- **GM test tools** (admin level 15, `/server market ...`): `sell <itemOid> <price> [ageHours]` lists an inventory
  item as an instant sale on the first registered bazaar through the normal `addSaleItem` path and can backdate the
  listing; `buysystem` buys the cheapest system listing through `buyItem`. They create and destroy real credits:
  use them on a sandbox.
- Unit test `SimulatedMarketLedgerTest` (4 cases: round trip, empty maps, damaged text ignored, JSON line).
- DevKit scenarios `economy/bazaar-buyer-setup` (three camp items at 5,000, backdated 80 h) and
  `economy/bazaar-system-sale`.

### Sandbox test, 2026-12-09

Backup `20261208-212830-before-guide-deploy` restored into sandbox `bazaar`; core3 built from a copy of the live
source plus these files in `/opt/swgemu-build/bazaar` (same Clang 19 RelWithDebInfo recipe, ~6 min) and copied over
the sandbox's `bin/core3` (the original is kept as `core3.live`).

| Check | Result |
|---|---|
| Unit tests (scratch copy of the build's bin, like `swg test unit`) | 4/4 new pass; 256/269 overall. The 13 failures (ZoneTest, SpaceZoneTest, CreatureObjectTest) all fail in SetUp connecting to MariaDB, which was down (live server stopped at the time) |
| `bazaar-system-sale` as Testclaude | pass; ledger `system_sale`, creditsDestroyed 105 (Food and Chemical Crafting Tool) |
| `bazaar-buyer-setup` as Testclaude and Testkit | pass 3/3 each: 6 listings at 5,000 (pool max 20,000), backdated 80 h |
| First hourly pass, 3,619 s after boot | `evaluated=5946 purchased=3 spentToday=15000`: one of Testclaude's (account 4), two of Testkit's (account 2); 3 `buyer_purchase` lines, creditsCreated 5,000 each, items destroyed |
| Six earlier listings made before the listing-time fix | not bought: their time was backfilled to the boot, so they were < 2 h old (the old behaviour) |
| Restart (SIGTERM save, start) | `daily state loaded: day=20796 spentToday=15000 reserveSpent=0 accounts=2 templates=2`: the day's counters were kept |

Not checked: a UTC day rollover after a reload (the reset code itself is unchanged), and the seller's bank by probe
(the payment path, `CreditManager::addBankCredits`, is unchanged; the server log shows each payment).

### To make it live (owner's call)

Sync the five source files (`AuctionManager.idl`, `AuctionManagerImplementation.cpp`, `SimulatedMarketLedger.h`,
`MarketCommand.h`, `tests/SimulatedMarketLedgerTest.cpp`), rebuild core3 and restart. The first boot starts the
day's counters from 0 (nothing saved yet); from then on restarts keep them. Nothing else to configure; the ledger
appears in `bin/log/` at the first purchase.

## Proposed (owner decides)

- **(suggested)** A DevKit report over `economy-ledger.jsonl`: credits created by the buyer vs destroyed by system
  sales, per day.
- **(suggested)** Add listing fees and expired system listings to the ledger.
