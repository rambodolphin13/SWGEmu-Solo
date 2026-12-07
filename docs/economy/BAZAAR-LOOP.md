# Economy accounting, loop 1: the simulated bazaar (GOALS.md goal 16)

Status: **written from the code, not yet checked on the server** (Claude, 2026-12-07). Code: commit 8edb91c64e,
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

1. **The daily limits are not saved.** The counters are fields on the AuctionManager (`AuctionManager.idl`, marked
   "persistent" in a comment) but the manager is created fresh at every boot, so all of them start at 0 after a
   restart. Each restart therefore reopens the full 10M (and 1M per account) for the rest of that UTC day. The
   first pass after a restart comes an hour later, so it is bounded by uptime, not by restarts alone.
2. **Double payment race, fixed in 0e37e938bc (not yet deployed):** the buyer released the listing's lock before
   paying and only deleted the listing afterwards, while it was still "for sale". A player buying it in that window
   paid the seller too, and then lost the item when the buyer deleted it. Now the buyer marks the listing SOLD
   while it holds the lock, and the player's instant buy rechecks under its own lock.
3. **Crash between paying and deleting:** credits and listing state are both saved by the periodic save, so a
   crash normally loses both together. Nothing marks a listing as paid in the database, so this relies on the save
   being consistent; with the fix above the listing is SOLD in memory before the payment.
4. **No transaction log** for simulated purchases (no `TransactionLog`); the only record is the always-on log line
   `Simulated market buyer purchased player listing: seller= account= ... price= spentToday=` and the hourly
   `Simulated market buyer pass: evaluated= purchased= spentToday= dailyBudget=`. Player purchases of system
   listings are logged as `INSTANTBUY`.
5. System listings are saved (`auctionitems` database) and survive restarts; the refill tops them up to 6,000 at
   start (and 120 s later, then hourly), at most 250 per call, up to 300 resource stacks.

## Proposed (owner decides)

- **(suggested)** Save the buyer's daily counters (for example in a small persistent object keyed by UTC day) so a
  restart doesn't reopen the budget. Fits offline-time rule 8.
- **(suggested)** Write a `TransactionLog` entry for each simulated purchase so created credits are visible next to
  real trades, and add a DevKit report: credits created by the buyer vs destroyed by system sales, per day.
- Check on the server (to do): one simulated purchase end to end with a test listing (needs a 2-hour-old listing
  and a forced pass, or a test-only command), and that the log lines above appear.
