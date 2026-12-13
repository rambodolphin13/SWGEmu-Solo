# Supply contracts v1: funded order and single settlement

G6 First Shared Contract, milestone C ("Supply a business and get paid once"). SOLO-ROADMAP.md, "First shared contract".
Server side by Claude, 2026-12-13. **Status: built and tested in Lua; not included in the server, not deployed.**

A Mos Eisley business orders a quantity of one item at a set quality. A solo player forages or buys it, brings it in,
and is paid once. Later a bot or a friend can fill the next order. The board, journal and bot helper are ready
for sandbox wiring. Reputation and news can read the same settlement result.

Code: `MMOCoreORB/bin/scripts/custom_scripts/businesses/supply_contracts/`

| File | What it is |
|---|---|
| `config.lua` | Settings and order templates (`SupplyContractsConfig`, `SupplyContractTemplates`) |
| `core.lua` | The settlement engine (`SupplyContractsCore`). Plain Lua with no core3 calls. Everything goes through adapters |
| `ledger_file.lua` | The ledger file, replaced atomically (`SupplyContractsFileStore`) |
| `supply_contracts.lua` | core3 binding: worker tick, request queue, adapters on the real API, `status.json` |
| `board.lua` | SUI order list, delivery actions, collection and personal receipt history |
| `journal.lua` | Worker-owned journal and completed job counts by player and issuer |
| `buyer.lua` | Bot selection and worker eligibility checks |

Tests are in `docs/businesses/tests/supply_contracts_test.lua` (see [Tests](#tests)).

## 1. The first order

| | |
|---|---|
| Template key | `mos_eisley_cantina_maroj` |
| Issuer | Mos Eisley Cantina kitchen (`city_business`, id `mos_eisley_cantina_kitchen`), paid from ledger account `city:mos_eisley` |
| Destination | Tatooine, Mos Eisley Cantina, main room (cell `1082877`, the cell Living World uses) |
| Contact | "Cantina kitchen steward", Mos Eisley Cantina, main room. **The NPC does not exist yet.** The board or contact is Codex's |
| Goods | Maroj melon, `object/tangible/food/foraged/foraged_fruit_s1.iff`. From forage (loot `foraged_maroj_melon`) or other players |
| Quantity | 10 units. Stack use counts add up, and an item without a count is 1 |
| Quality rule | Exact template and condition damage 0. Only the top level of the supplier's own inventory counts, so bags and equipped items are excluded |
| Payout | 2,000 credits, escrowed when the order is created. Fee 0 % |
| Deadline | 72 h after creation. A claim holds the order for 30 min |
| Funding | `city:mos_eisley` is seeded once with 20,000 on the first start. The worker keeps one order of this template open |

The numbers are placeholders for the owner. Why this item: core3 Lua can read and set an item's use count and
condition but cannot read resource quality or split a resource stack, so a resource order needs a C++ binding
(see [Open questions](#11-open-questions)).

## 2. Order record

One record per `orderId`, stored in the ledger. The board gets a read-only copy from `SupplyContractsCore.view(o)`.

| Field | Meaning |
|---|---|
| `orderId` | `sc-00001` and up. Never reused |
| `templateKey` | The template it came from |
| `issuer` | `{kind, id, name, account}`. `account` is the ledger account the payout is escrowed from |
| `destination` | `{planet, city, building, cell, label}` |
| `contact` | `{name, where}` |
| `goods` | `{kind = "item", template, label, howToGet}` |
| `quantity` | Units wanted |
| `qualify` | `{template, maxConditionDamage}`, the quality rule (section 1) |
| `payout`, `feeRate` | Credits paid once, and the share kept as a fee (`floor(payout * feeRate)`) |
| `createdAt`, `deadline` | Epoch seconds |
| `status` | `open`, `claimed`, `settling`, `held`, `settled`, `cancelled` or `expired` (section 3) |
| `claimant`, `claimExpiresAt` | `{id, name, kind = "player" or "bot"}`, the current holder |
| `takenUnits` | Units already taken (above 0 only while `held` or after settlement) |
| `escrow` | `{account, amount, remaining, paid, owed, fee, refunded}`. Always `amount = remaining + paid + owed + fee + refunded` |
| `settlement` | Present only while `settling`: the saved plan (see section 4) |
| `receipt` | Present once settled or partly paid (section 5) |
| `nextJob` | `{key, text}`, the follow-up the contact offers (roadmap step 5) |
| `history` | `{at, what, by}` lines for GMs |

## 3. Lifecycle

```
open --claim--> claimed --(30 min)--> open
open/claimed --submit OK--> settling --> settled            (paid, or owed when the bank is full)
settling --goods changed mid-way--> held (some units kept) or claimed (none kept)
held --submit the rest--> settling --> settled
open/claimed --cancel / deadline--> cancelled / expired     (escrow refunded to the issuer)
held --cancel / deadline--> cancelled / expired             (taken units paid pro rata, rest refunded)
settling: no cancel, no expiry, no other supplier. It always finishes, at the latest when the supplier is online.
```

## 4. Settlement interface

There is one entry point. The worker is the only caller:

```lua
result = engine:submit(orderId, claimant, requestId)   -- claimant = {id, name, kind}
```

`claim(orderId, claimant)`, `release(orderId, claimantId)`, `cancel(orderId, by)`, `collectOwed(claimantId)`,
`expireAll()`, `reconcile()` and `claimIncome(saleKey, source, amount, ref)` complete the set. Every call returns
`{ok, code, message, ...}`.

| `code` | Meaning | Game effect |
|---|---|---|
| `settled` | Delivered and paid (`receipt.payoutState = "paid"`) or held as owed (`"owed"`) | Goods taken, credits paid once |
| `already_settled` | Repeat by the same supplier. Returns the same `receipt`, `duplicate = true` | None |
| `taken` | Another supplier filled it | None |
| `claimed_by_other` | Someone else holds the claim, or a held order is waiting for its supplier | None |
| `in_progress` | Someone's delivery is being settled | None |
| `insufficient_stock` | Not enough matching units. Reports `have` and `need` | None |
| `wrong_quality` | Some matching units fail the rule. Reports `rejected` | None |
| `wallet_full` | The bank cannot take the payout (above `maxCredits`, 2,000,000,000) | None |
| `offline` / `pending_recovery` | Supplier not online. An interrupted delivery waits for them | None |
| `held` | Goods changed during an interrupted delivery. `takenUnits` stay on the order, and nothing is paid until the rest arrives | Units already taken stay taken |
| `cancelled` / `expired` | Order closed | None |
| `store_error` | The ledger could not be written. Nothing was taken | None |

How it stays single (each step can be checked after a crash):

1. **Precheck**, with no changes: order state, claim, deadline, eligible units, room in the bank.
2. **Write-ahead intent**: `status = "settling"` and `settlement = {plan, gross, fee, net, receiptId}` are saved
   before anything happens in the game. Each plan step is `{oid, before, take, after}`. If this save fails, nothing
   happens.
3. **Goods**: each step is applied only while the stack still shows `before`. A full stack is destroyed and a partial
   one is set to `after`. A step is done when the object is gone (`after = 0`) or shows `after`. Running a step twice
   never takes twice.
4. **Money**: a payment marker sits on the character, `readScreenPlayData(player, "SupplyContracts",
   "paid:<orderId>") = receiptId`. It is written **in the same call** that adds the bank credits. With the marker
   present, nothing is paid again. If the bank filled up between the precheck and payment, the payout goes to
   `ledger.owed` and the supplier collects it later.
5. **Finalize**: escrow released, receipt written, `status = "settled"`, one `settled` event.

**Recovery (`reconcile()`, every tick).** A `settling` order is driven to the end from whatever the game shows. A
`settled` order from an earlier boot is checked once when its supplier is online. If the game rolled back to its last
save (goods back, credits and marker gone), the same settlement is replayed with the same receipt and amounts.
Otherwise it is marked `confirmedBoot`. core3 saves objects periodically while the ledger file is written
immediately. This check covers that gap.

**Concurrency.** core3 runs Lua callbacks in several states and threads. Nobody but the worker tick changes the
ledger. Players, the board and bots append a request line to `requests.txt`, and the worker handles one line at a
time. Simultaneous submissions are simply handled in order: the first one settles and the rest get `taken`. The
worker also refuses re-entry on an order it is settling (`in_progress`).

## 5. Receipt and what readers use

```lua
receipt = { receiptId = "sc-00001-r1", orderId, claimantId, claimantName, claimantKind = "player" | "bot",
            units, template, gross, fee, net, payoutState = "paid" | "owed", settledAt, boot,
            goods = { {oid, before, take, after}, ... }, saleKey = "supply:sc-00001",
            partial = true?, closedBy = "cancelled" | "expired"?, shortfall = n? }
```

Readers never change the ledger. They read through `SupplyContracts:listOrders()`, `getOrder(id)` or
`eventsSince(seq)` in core3, or through `bin/supply_contracts/status.json` from the DevKit.

| Reader | Reads | Rule |
|---|---|---|
| Board (Codex) | `listOrders()`, `getOrder(id)`, `getOwedBalance(playerId)` | Queues claim, release, delivery or collection. The worker sends the result through `tell`. Refresh after the message |
| Bot buyer (Codex) | The same views. Submits like a player. `kind = "bot"` comes from `botNames` | Bots use the same path, with no shortcut |
| Journal (Codex) | `settled`, plus `expired` and `cancelled` with a partial receipt on the order | One entry per `receiptId` |
| Reputation | `settled` events (`claimantId`, `claimantKind`, `orderId`, issuer) | One standing change per `receiptId`. It may ignore or reduce bot suppliers |
| News | `settled` events | One story per `receiptId` |

Events (`ledger.events`, newest last, the last 500 are kept): `order_created`, `claimed`, `released`,
`claim_lapsed`, `settle_started`, `settled`, `held`, `rolled_back`, `replay`, `confirmed`, `shortfall`,
`owed_paid`, `cancelled`, `expired`, `income_claimed`, `funded`, `boot`. Each has `seq`, `at`, `type` and `orderId`.
A consumer keeps its own last `seq`. A `replay` never produces a second `settled` event.

## 6. Anti-double-income rule

**Every sale has one key, and only the first income source booked on it counts.** `ledger.income[saleKey] =
{source, amount, ref}`. `claimIncome` returns `income_taken` for any other source.

- Settlement books `supply:<orderId>` as `contract_delivery`, the supplier's payout.
- The BUSINESS-V2 patron simulator and real employees must call `claimIncome` for any income they book from contract
  goods, using the same key. A real delivery and simulated patrons therefore cannot both earn on one sale.
- v1 issuers are city businesses, so there is no player-business income at all. When player businesses issue orders
  (C++ treasury hook, see Open questions), their patron income from contract stock must use this registry.

## 7. Failure cases (roadmap step 4) and where they are tested

| Case | Behaviour | Test section |
|---|---|---|
| Insufficient stock | `insufficient_stock`. Ledger byte-identical, goods and bank unchanged | insufficient stock (7) |
| Wrong item | Other templates never count (`have = 0`) | wrong item (4) |
| Wrong quality | `wrong_quality`. Damaged stacks are never taken, even when good ones settle the order | wrong quality (7) |
| Cancellation | Escrow refunded. Submit and second cancel refused. Cancel during settlement gets `in_progress`. A held order is paid pro rata | cancellation (13), R9, held expiry |
| Simultaneous claims | Claim lock with lapse. Two requests in one pass: one `settled`, one `taken`. Re-entry mid-settlement gets `in_progress` | simultaneous claims (18) |
| Repeat submission | 10 repeats with the same or new request ids return the same receipt. One payout, one take, one `settled` event | repeat submission (15) |
| Full wallet | Refused before anything is taken. In the race, the payout goes to `owed` and `collectOwed` pays it once | full wallet (19) |
| Restart between delivery and acknowledgment | R1–R11: crash before goods, after goods, after payment, rollback of the game save (full and credits-only), offline supplier, goods changed (held), store failure, partial stack | restart (70) |
| Every crash point | 5 operations × 4 positions × 3 rollback modes × 2 fee rates = 120 runs. Each ends settled and paid once, or untouched if the intent was never saved. Credits conserved | sweep (1 check, 120 runs) |

## 8. Persistence and files

`bin/supply_contracts/` (relative to core3's working directory, like `world_events/`):

- `ledger.lua`: the whole ledger as Lua data. The worker writes `.tmp` and then calls `os.rename`. A leftover `.tmp`
  is ignored. If the file exists but cannot be parsed, the worker stops: it never starts fresh over real orders.
- `requests.txt`: `<requestId>|<action>|<orderId>|<playerOid>`, appended by any thread. Actions: `submit`, `claim`,
  `release`, `collect`, plus `create <templateKey>` and `cancel` from the kit or a GM (`playerOid` 0). Requests
  already in the file at start are skipped. A line without its newline waits for the next tick.
- `status.json`: accounts, order views, owed payouts, the last 50 events and the audit result, for the DevKit.

## 9. Deploy (owner approval needed; nothing below has been done)

1. Create `bin/supply_contracts/` on the server.
2. In the disposable sandbox, add the four includes from the header of `supply_contracts.lua` to
   `custom_scripts/screenplays/screenplays.lua`, followed by `journal.lua`, `buyer.lua` and `board.lua` from
   that same directory. Bind a steward or terminal in cell 1082877 to `SupplyContracts:openBoard(pPlayer)`.
   Call `SupplyContractBuyer:trySubmit(pBot)` from a visiting bot's behaviour. No NPC, scheduler or include
   registration ships with these modules.
3. Sandbox first: test a forage → submit → relog → restart scenario with a real character, including a `kill -9`
   between submit and the next save, and compare bank, inventory and `status.json`.
4. Lua only. No build, no TREs, no database change.

### Board and worker checks for codex-g6, slot 5

Verify actual SUI line wrapping, cancellation, stale clicks, optional claim, release and automatic claim lapse.
Test two suppliers in the same tick, a held remainder, pro rata closure, a full bank and repeated collection.
Compare the journal before and after restart. The worker writes `bin/supply_contracts/journal.lua` atomically.
Its `entries` table doubles as the receipt ID set. The cursor and completed player job counts are in the same
file. A missed event window triggers a scan of retained order receipts. Partial deliveries and bots get history
only. The receipt detail reads current payout state from the order. Counts are local to this journal.

Proposed bot defaults in `config.lua` give players the first 24 hours and preserve 10,000 unescrowed city credits
before a new bot delivery. The existing escrow covers that delivery. The next player order can draw on the
reserve. A bot can finish its own held delivery. Human requests run before bot deliveries in the same batch.
Test with a configured name and real inventory at the venue. Check that a fresh order remains for the player.

## 10. Known limits

- **Gone vs consumed.** After a crash, an object missing from a planned full-stack step counts as taken. If the
  supplier eats or destroys that stack in the seconds between logging in and the next tick's `reconcile()`, they are
  paid for it. A stack that was traded away or changed is detected (`-1`, or a different count). Closing this fully
  needs a login hook that runs reconcile before the player can act, or a "contract crate" container.
- **Two persistent objects.** Credits sit on the creature and the marker on its PlayerObject. Both change in one call
  and are saved in the same save pass, but they are not one database transaction. A crash in the middle of a save
  could split them. That is rarer than everything recovery covers, and the next `confirm` would see it as a rollback
  and pay again.
- Only top-level inventory counts. Containers inside the inventory are ignored.
- Owed payouts are collected through the board. They are not collected on login yet.

## 11. Open questions

For Gemini's review and Codex's board and bots:

1. **Board transport.** Is the request file plus `result(requestId)` polling acceptable for the board UI, or should a
   conversation handler wait one tick and then show the result? Results stay in shared memory for the server's
   lifetime.
2. **Claim before submit.** Submit claims implicitly today. Should the board require an explicit claim, so the order
   shows "claimed by Ana" while she gathers?
3. **Bot suppliers.** Should bots fill orders on the same terms (full payout), or only orders marked for bots? Should
   reputation and news ignore `claimantKind = "bot"`? The engine records the kind and does not judge it.
4. **Contact NPC.** Should the steward be a Living World resident (Codex's roster) or a static board NPC? Its cell is
   fixed (1082877) and coordinates are still open.
5. **Next job (step 5).** `nextJob` is data only. Who offers it: the contact conversation (Codex) or `keepOpen`?
6. **Owner numbers.** 10 melons for 2,000 credits, 72 h, 30 min claims, a 20,000 city seed and a 0 % fee.
7. **Resource orders and player-business issuers** need two C++ bindings, owner's call: read resource attributes and
   split a resource stack (for OQ rules), and debit or credit a `BusinessManager` treasury (so a player's Cantina
   can issue orders and its patron income can use `claimIncome`).

## Tests

```
# from the SWGEmu-Solo root; any Lua 5.3 (the run below used WSL liblua5.3, the library core3 links)
lua5.3 docs/businesses/tests/supply_contracts_test.lua
lua5.3 docs/businesses/tests/supply_contract_board_test.lua
```

2026-12-13 run: **238 pass, 0 fail** for settlement and **69 pass, 0 fail** for the board, journal and buyer.
All seven modules and both suites pass a Lua 5.3 `luaL_loadfile` syntax check.

| Section | Pass | Fail |
|---|---|---|
| order record and funding | 15 | 0 |
| happy path | 15 | 0 |
| insufficient stock | 7 | 0 |
| wrong item | 4 | 0 |
| wrong quality | 7 | 0 |
| cancellation | 13 | 0 |
| simultaneous claims | 18 | 0 |
| repeat submission | 15 | 0 |
| full wallet | 19 | 0 |
| restart between delivery and acknowledgment (R1–R11) | 70 | 0 |
| crash at every step (120 runs in one check) | 1 | 0 |
| fees and expiry of a held order | 14 | 0 |
| deadline | 3 | 0 |
| anti-double-income | 5 | 0 |
| bots and readers | 5 | 0 |
| ledger file (real file store, atomic replace, restart) | 9 | 0 |
| core3 binding against API doubles (start, keepOpen, queue, double click, partial line, restart) | 18 | 0 |

The doubles model core3's API as the binding uses it. They do not prove behaviour in core3 itself. That is the
sandbox step in section 9.
