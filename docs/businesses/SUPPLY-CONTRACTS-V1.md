# Supply contracts v1: funded order and single settlement

G6 First Shared Contract, milestone C ("Supply a business and get paid once"). SOLO-ROADMAP.md, "First shared contract".
Settlement by Claude, board and steward by Codex, 2026-12-13. **Sandbox only. Live includes remain unchanged.**

A Mos Eisley business orders a quantity of one item at a set quality. A solo player forages or buys it, brings it in,
and is paid once. The steward opens the board and journal. A visiting bot still needs a behaviour hook.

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
| `steward_mobile.lua`, `steward_conversation.lua`, `steward.lua` | Kitchen droid, greeting, spawn and board handler |

Tests are in `docs/businesses/tests/supply_contracts_test.lua` (see [Tests](#tests)).

## 1. The first order

| | |
|---|---|
| Template key | `mos_eisley_cantina_maroj` |
| Issuer | Mos Eisley Cantina kitchen (`city_business`, id `mos_eisley_cantina_kitchen`), paid from ledger account `city:mos_eisley` |
| Destination | Tatooine, Mos Eisley Cantina, main room (cell `1082877`, the cell Living World uses) |
| Contact | "Cantina kitchen steward", Mos Eisley Cantina, main room. Spawned by the sandbox steward module |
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
| `store_error` | The ledger write failed. Only a failed initial intent guarantees no effect. Check recovery before retrying | None |

How it stays single (each step can be checked after a crash):

1. **Precheck**, with no changes: order state, claim, deadline, eligible units, room in the bank.
2. **Write-ahead intent**: `status = "settling"` and `settlement = {plan, gross, fee, net, receiptId}` are saved
   before anything happens in the game. Each plan step is `{oid, before, take, after}`. If this save fails, nothing
   happens.
3. **Goods**. Only the saved OIDs are eligible on replay. An unpaid, untouched original can still
   be debited. A changed step is held or rolled back. A fresh submit with a new request ID is
   required to deliver a replacement. A paid receipt never initiates another debit. Record a
   shortfall for mismatches on a finished order without reopening it.
4. **Money**. Core3 locks the player's CreditObject, checks capacity and stores the receipt keyed by
   order alongside the bank increment in one serialized object. A repeat returns success for the
   same receipt without paying again. The PlayerObject screenplay marker is a compatibility mirror.
   A bank refusal creates a durable owed row. Collection uses that row as its intent, clears any old
   confirmation and records paymentBoot. A rolled-back collection is checked again on a later boot.
   A held cancellation or expiry records pendingClose before paying the pro rata -p1 receipt.
5. **Finalize**. Acknowledge only after the final ledger write succeeds. Escrow, income, receipt,
   status and the single settled event are committed together. A write failure stops this worker.
   Correct the storage problem before restarting it.

**Recovery**. The worker finishes interrupted intents when the supplier is online. A later boot
checks unconfirmed receipts against the wallet. A missing bank record replays the same payment
or records a debt. A durable credit survives the loss of the entire screenplay mirror. A receipt
that needs replay keeps its original ID, settlement time, close reason and economics. Events keep
increasing their seq, with replay and confirmed separate from settled.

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

- `ledger.lua` is authoritative. Schema 2 requires the CreditObject receipt binding. Missing files,
  invalid schema, gaps in order or event numbering, bad escrow and inconsistent debts stop loading.
  Writes check write, flush, close, file fsync, rename and directory fsync. The native sync helper
  accepts only the two temporary state files and their directory on Linux. A leftover temporary
  file has no authority.
- `journal.lua` is a rebuildable receipt and standing index. It uses the same replacement protocol.
- `requests.txt`: `<requestId>|<action>|<orderId>|<playerOid>`, appended by any thread. Actions: `submit`, `claim`,
  `release`, `collect`, plus `create <templateKey>` and `cancel` from the kit or a GM (`playerOid` 0). Requests
  already in the file at start are skipped. A line without its newline waits for the next tick.
- `status.json`: accounts, order views, owed payouts, the last 50 events and the audit result, for the DevKit.

## 9. Sandbox registration

Build Core3 with the CreditObject IDL, LuaCreatureObject and DirectorManager changes.
Registration alone is insufficient. Only for a newly provisioned world, create an empty writable
`bin/supply_contracts/` and run the following once from the sandbox bin directory with Lua 5.3
after staging the modules. Preserve all four sidecar files on upgrades and restores. Never initialize
over a missing production ledger. Schema 1 was sandbox-only and has no authoritative bank proof.
Keep old saves isolated for manual reconciliation.

```lua
local dir = "scripts/custom_scripts/businesses/supply_contracts/"
dofile(dir .. "core.lua")
dofile(dir .. "ledger_file.lua")
local file = SupplyContractsFileStore.new("supply_contracts/ledger.lua")
assert(not file:load())
assert(file:save(SupplyContractsCore.emptyLedger()))
```

The worker commits the seed and first boot together. A failed start schedules no tick.
DevKit captures ledger, journal, request queue and status alongside the database backup. A ledger
change across the snapshot aborts capture. Retry in a quiet period. The manifest covers all captured
files. Restore validates the sidecar before replacing a sandbox and never borrows the running world's
state. Backups from before registration remain usable without G6.

Copy the ten Lua modules into
`bin/scripts/custom_scripts/businesses/supply_contracts/`. Append each block to the indicated file
under the sandbox's `bin/scripts/` before starting Core3. A live deployment needs separate owner approval.

```lua
-- custom_scripts/mobile/serverobjects.lua
includeFile("../custom_scripts/businesses/supply_contracts/steward_mobile.lua")

-- mobile/conversations.lua
includeFile("../custom_scripts/businesses/supply_contracts/steward_conversation.lua")

-- custom_scripts/screenplays/screenplays.lua
includeFile("../custom_scripts/businesses/supply_contracts/config.lua")
includeFile("../custom_scripts/businesses/supply_contracts/core.lua")
includeFile("../custom_scripts/businesses/supply_contracts/ledger_file.lua")
includeFile("../custom_scripts/businesses/supply_contracts/supply_contracts.lua")
includeFile("../custom_scripts/businesses/supply_contracts/journal.lua")
includeFile("../custom_scripts/businesses/supply_contracts/buyer.lua")
includeFile("../custom_scripts/businesses/supply_contracts/board.lua")
includeFile("../custom_scripts/businesses/supply_contracts/steward.lua")
```

Talk to the Cantina kitchen steward in cell 1082877 at local x 17, z -0.895, y 3.
The conversation opens the order list directly. Wait for the worker's message and choose Refresh.
The optional bot entry point is `SupplyContractBuyer:trySubmit(pBot)`.

### Slot 5 integration, 2026-12-13

Restored `20261213-150003-auto` on `codex-g6` with the backup kit. All scenarios used
`swg test run <file> --sandbox codex-g6 --as codex` with Testcodex. The disposable probe
printed bank, matching top-level objects, raw use count, normalized units, zero-damage count and
both screenplay markers at board open. To test a stale delivery it enqueued another submit for
`sc-00001` through the normal worker. To force debt it returned false from the wallet's pay
adapter after preflight on order two. Collection used the real wallet. No probe ships in the modules.

Two earlier failures required a fresh restore. Reusing a SceneObject wrapper across inventory
lookups raised a container bounds exception. Destroyed objects also remained addressable by ID,
so a delivery removed ten melons but credited zero. The binding now rebinds the inventory each
iteration and records its own successful removals for the tick after verifying detachment.
The Lua doubles reproduce both behaviours.

| Final run on the fresh restore | Matched | Evidence |
|---|---:|---|
| g6-claim | 4/4 | One restored melon plus nine GM-created `foraged_fruit_s1.iff` objects. All ten undamaged, raw use count zero each, one unit each. Viewed and claimed sc-00001. |
| g6-deliver | 8/8 | Ten removed, bank 101900 to 103900, marker and paid journal receipt sc-00001-r1. |
| g6-repeat | 5/5 | Worker returned `already_settled`, bank unchanged, one receipt. |
| g6-owed | 6/6 | Ten new melons removed, 2000 owed, bank 103900, no second marker. |
| g6-collect | 7/7 | Collected 2000 once, zero owed, bank 105900, paid receipt sc-00002-r1. |
| g6-restart | 9/9 | Full save, restart and repeat. Zero melons, same bank, both markers, two receipts and two completed jobs. |
| g6-saved | 8/8 | Second full-save restart. Same bank, no goods returned, both markers and receipts, second job paid, no outstanding debt. |
| Total | 47/47 | Seven QA scenarios on the final restore. |

Journal `lastSeq` was 7 after the first delivery and 11 after collection. Boot 2 advanced it to 12,
then two `confirmed` events advanced it to 14. Both orders had `confirmedBoot = 2`. The ledger
audit passed with two settlements, one collection and no replay. Boot 3 retained both confirmations
and advanced the ledger and journal to 15 with only the new boot event. The test exercised real SUI
messages through the QA client. It did not verify graphical layout, gathering by forage, or an
interrupted database save.

### SWG-014 through SWG-017 crash drill, 2026-12-13

The kit restored `20261213-150003-auto` into disposable `codex-g6fix` slot 5. The isolated Linux
build used Solo `8309d92d91` plus the four native files in this change, Clang 19 Release -O1,
binary SHA-256 `049866e349a967b09f44eb207666bc9ae7fe1d53e5b2d067334fef6b33a29d47`.
All QA runs used `swg test run` with `--sandbox codex-g6fix --as codex`. The first claim matched
3/4 because the probe printed 101900.0. After correcting the numeric matcher we released and
reclaimed that order with the same ten melons. Counts below include only the passing cases.
Probe hooks and registration changes were confined to the disposable copy.

| g6fix scenario | Matched | Observed |
|---|---:|---|
| release, claim | 4 + 4 | The steward released and reclaimed order 1. |
| deliver, repeat | 8 + 5 | Bank 101900 to 103900. Stale submit produced one receipt and one credit. |
| owed, collect | 6 + 8 | Probe refused the order 2 payment after preflight. Full save and restart. Boot 2 confirmed the debt at seq 15 and collected at 16. |
| replay | 9 | SIGKILL after collection before a world save. Boot 3 replayed sc-00002-r1 at 18, bank 105900, two jobs, no debt. |
| fault, use, fresh | 5 + 2 + 2 | Probe set a real Maroj use count to 15. Delivery left five and paid 2000 through the native method without a screenplay mirror. Injected final write failure kept the ledger settling. Probe removed five, then GM supplied ten separate new objects. |
| interrupted | 3 | Clean save and boot 4 with acknowledgment still failing. Native credit persisted, journal still had two receipts, all ten new melons present. |
| recovered | 9 | SIGKILL and boot 5 after clearing the write fault. Bank 107900, ten untouched, three paid receipts and three jobs. |

DevKit captured the interrupted boot 4 state through `backup_wsl.create` with both SQL readers
routed to the slot 5 socket. Verification passed 33/33 BerkeleyDB files. After the next SIGKILL
we withheld ledger.lua. Restore refused before replacing the existing sandbox. With the ledger
returned, `backup_wsl.restore` recreated the same slot from that SQL and BerkeleyDB snapshot.
All four sidecar files matched byte-for-byte. The test build and scripts were reapplied separately.

The restored boot 5 passed `g6fix-restored` 9/9, bringing the passing scenarios to **74/74**.
Both paths finished with seq and journal cursor 24, three settled events, one owed_paid, one replay,
zero debt and the same wallet, items and job counts. The third receipt retains a ten-unit shortfall
flag because the original partial stack disappeared. No replacement was debited. The forced stack
and payment refusal exercise server state, not natural foraging, normal stacking or an actual full bank.
This drill tested process crashes. Host power loss and concurrent inventory trades remain untested.

### Further board and worker checks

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
- **Durability boundary**. Wallet and authoritative receipt share one record. World objects and the
  external ledger have independent checkpoints. An ambiguous changed or moved OID needs review.
  The adapter still lacks a single trade lock spanning validation and item mutation. There is no
  automated migration from the earlier sandbox schema or protection against restoring unmatched
  snapshots outside the kit.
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

2026-12-13 SWG-014 through SWG-017. **271 pass, 0 fail** for settlement (239 before)
and **69 pass, 0 fail** for the board, journal and buyer.
All ten modules and both suites pass a Lua 5.3 `luaL_loadfile` syntax check.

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
| full wallet | 20 | 0 |
| restart between delivery and acknowledgment (R1–R11) | 70 | 0 |
| crash at every step (120 runs in one check) | 1 | 0 |
| fees and expiry of a held order | 14 | 0 |
| deadline | 3 | 0 |
| anti-double-income | 5 | 0 |
| bots and readers | 5 | 0 |
| ledger file (real file store, atomic replace, restart) | 9 | 0 |
| core3 binding against API doubles (start, keepOpen, queue, double click, partial line, restart, split saves, failed boot) | 22 | 0 |
| G6 recovery regressions | 28 | 0 |

DevKit `8db18a32` adds five supply backup tests. From DevKit run
`python -B -m unittest discover -s tests -p test_supply_backup.py`. Windows and Debian both passed 5/5.
The Debian sandbox helper suites passed 11/11. Section 9 records the separate Core3 sandbox checks.
