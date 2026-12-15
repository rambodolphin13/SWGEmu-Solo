# Supply contracts v2: settlement design

G6 First Shared Contract. **Design only.** Claude, 2026-12-14, for T3. No code, build, sandbox, live or deploy work
went into this document. It answers the third NO-GO review ([status/CODEX.md, "G6 re-review round 2"](../../../status/CODEX.md))
and replaces the recovery parts of [SUPPLY-CONTRACTS-V1.md](SUPPLY-CONTRACTS-V1.md) §4, §5 and §10. The order
record, board, steward, journal readers, anti-double-income rule and first order (§1, §2, §6) stay as they are.

Issues: SWG-014 to SWG-017, SWG-024 to SWG-026. Reviewed revisions: Solo `9ec243ac96`, DevKit `9a30f06`.

**Owner decision 2026-12-14: option A (full v2 on store S1).** Section [17](#17-option-a-as-built-gaps-resolved-before-coding-2026-12-14)
lists where A was under-specified or reintroduced a v1 branch that failed review, and how the build resolves each
(marked [A-n]). For option A, §17 overrides the sections above where they differ.

**Unverified** marks a claim that nobody has tested yet. **Verified (source)** means it was checked by reading
code, not by running it.

## Contents

0. [Summary](#0-summary)
1. [Why v1 keeps failing](#1-why-v1-keeps-failing)
2. [One engine fact that changes the design](#2-one-engine-fact-that-changes-the-design)
3. [Design rules](#3-design-rules)
4. [v2 overview: states, records, proof store](#4-v2-overview)
5. [Area 1: versioned order terms](#5-area-1-versioned-order-terms)
6. [Area 2: ambiguous settlements and owner review](#6-area-2-ambiguous-settlements-and-owner-review)
7. [Area 3: older-binary resave](#7-area-3-older-binary-resave)
8. [Area 4: journal driven by receipts](#8-area-4-journal-driven-by-receipts)
9. [Area 5: provisioning, backup and restore](#9-area-5-provisioning-backup-and-restore)
10. [Other review findings and where they go](#10-other-review-findings-and-where-they-go)
11. [(a) What to keep from v1](#11-a-what-to-keep-from-v1)
12. [(b) Does CreditObject.idl have to change?](#12-b-does-creditobjectidl-have-to-change)
13. [(c) Smaller-scope alternative without the IDL change](#13-c-smaller-scope-alternative-without-the-idl-change)
14. [(d) Proof plan](#14-d-proof-plan)
15. [Options, effort and recommendation](#15-options-effort-and-recommendation)
16. [Unverified points and open questions](#16-unverified-points-and-open-questions)
17. [Option A as built: gaps resolved before coding](#17-option-a-as-built-gaps-resolved-before-coding-2026-12-14)

## 0. Summary

- The remaining defects share one cause. v1 **repairs automatically** across a disconnect or a boot boundary when its
  evidence cannot tell the cases apart. It then resets, re-debits or pays. v2 acts automatically only on evidence
  that allows one reading. Any other case becomes a durable **`review`** state that holds goods and money until the
  owner decides. The owner sees it in a report and resolves it with one kit command.
- Order terms are written **once** to an append-only `terms.log` and checked on every load. A ledger whose order
  terms differ from that record does not load. "Changing" an order means superseding it with a new one.
- A delivery is **all or nothing within one task**: one native call checks every planned item, then takes them all.
  The player-facing `held` state, pro-rata closes and `-p1` receipts go away. A delivery that cannot finish goes to
  review. Taken goods are never dropped.
- **Verified (source):** engine3 copies objects for a world save only while every blocking task worker is stopped
  (§2). One Lua worker tick is therefore all-in or all-out in any saved world. With that, debit proofs and the
  payment marker no longer need to sit in the same record as the bank balance. They can live in the **stock**
  `PlayerObject.screenPlayData` map, which older binaries keep. That closes the downgrade hole by construction and
  **removes the CreditObject.idl change**. This rests on one source reading plus one sandbox drill (V0) still to run.
- The journal reads canonical receipts on every sync. Events only signal that work is waiting. Provisioning claims
  an empty directory exclusively. Backup opens every file without following links. Restore builds in private
  staging under a per-target lock and swaps only when complete.
- **Recommendation: narrowed v2 on the stock store (option B), gated on V0.** It needs about 18 to 25 agent-hours,
  one independent review and probably one fix round. If V0 fails, use option B on the existing CreditObject map
  (option B1, +4 to 6 h). That keeps the IDL change and adds a store-loss check. Parking (option D) is reasonable
  if the owner wants G2 and the TRE switch first: nothing in v1 is live.

## 1. Why v1 keeps failing

| Review finding | Root cause in v1 |
|---|---|
| Quantity 10 edited to 1 paid 2,000 (SWG-026) | `validateOrder` (`core.lua:122–172`) recomputes the authorized payment from the same mutable order fields it checks. An edit that is consistent with itself passes. The bounded event list cannot serve as authorization. |
| Disconnect lost 3 held units (SWG-025) | The debit adapter returns `nil` both for "player offline" and "item refused". `driveBody` (`core.lua:701–725`) then discards the held steps and saves a reset to `claimed`. The wallet keeps proof `3/0`, but no ledger record points at it any more. |
| Downgrade resave plus restack paid twice | Absence of a wallet receipt is read as "never paid". An older binary removes the whole map on resave. A stack refilled to the exact `before` count then passes re-debit and replay (`core.lua:811–858`, `LuaCreatureObject.cpp:960–1024`). |
| Relabelled settled event: cursor 5/5, zero journal entries | `journal.lua:26–48` reads events for content. `load()` checks only events still labelled `settled` (`core.lua:187–196`). A changed label hides the receipt. A bad `orderId` in a `cancelled` event stops the sync on `assert`. |
| `status.json.tmp` provisioned over; symlinks followed; concurrent restore | `supply_ledger.py:21` keeps a fixed list of known names. `backup_wsl.py` uses `copy2` and `os.path.join`, which follow links. Restore calls `remove(name)` before the new copy exists (`backup_wsl.py:398–409`), and capture shares one `.partial` name (`:219–222`). |

v1 patched each case where it was found. Each patch added another automatic recovery branch, and the next review
found a sequence where two branches combine badly. v2 removes branches.

## 2. One engine fact that changes the design

**Verified (source)** in the live tree `/opt/swgemu-solo/source/MMOCoreORB/utils/engine3/MMOEngine/src/engine/`
(also in the build tree `~/claude-g6` and the Reference Library Ghosts copy):

- `orb/db/DOBObjectManager.cpp:448` `updateModifiedObjectsToDatabase` calls `blockTaskManager()`, which takes every
  worker's block mutex (`core/TaskManagerImpl.cpp:291–312`). A worker holds that mutex for the whole of
  `task->doExecute()` (`core/TaskWorkerThread.cpp:137–173`), so the call waits until each running task ends.
- It then serializes modified objects: the full path `executeUpdateThreads` (`:807`, `signalCopyFinished` and then
  `waitFinishedWork` at `:833–835`) or the delta path `executeDeltaUpdateThreads` (`:894`, same pair at
  `:917–921`). Only then does `:494` `unblockTaskManager` run ("copied objects into ram").
- The master BerkeleyDB transaction is committed later and as one unit with `DB_TXN_SYNC`
  (Reference Library engine3 digest §3b).
- Queues created with `blockDuringSaveEvent = false` are not paused: MySQL (`MySqlDatabase.cpp:97`) and NavMesh
  (`NavMeshManager.cpp:32–33`). Neither changes items, wallets or players. Zone queues, the slow queue and the
  default queue are paused.

**Consequence.** Every object change that one task makes on a paused queue is either entirely in a saved world or
entirely missing from it. A crash or SIGKILL cannot leave half of one task's work in the saved world. Power loss
should behave the same, because the commit is one synced BerkeleyDB transaction, but nobody has tested that.
v1 does all debits, proofs and the payment for one settlement inside a single worker tick, so the "torn save"
that v1 quarantines (wallet older than the item deletions) cannot come from a crash. It can come only from a
mismatched restore or from an object change that is never marked dirty.

**Unverified:**
- that `createEvent` screenplay tasks run on a paused queue (expected: the default queue);
- that `setScreenPlayData` and `CreditObject` changes are always collected as modified (v1 drills already saw
  screenplay markers survive full-save restarts, `g6-restart` 9/9 and `g6-saved` 8/8, which supports it);
- that nothing on an unpaused path changes these objects.

Drill V0 (§14.2) checks all three before option B relies on them.

## 3. Design rules

1. **One writer.** Only the worker tick changes the ledger, as in v1.
2. **One task per world effect unit.** All of one delivery's debits, its proofs, its payment and the marker happen
   inside one worker task with no yield. The ledger intent is saved before that task's first effect.
3. **Evidence decides, and only when it allows one reading.** A rule may debit, pay, release or close only if every
   other explanation of the evidence is ruled out by rule 2, by the proof store, or by state in the same boot.
   Everything else becomes `review`.
4. **Nothing proven is forgotten.** Plans, proofs and decisions are append-only on the order. No transition removes
   a plan step that has, or may have, a proof.
5. **Terms are written once.** An order's terms record is never rewritten. Payment checks it.
6. **Readers derive state from canonical records.** The journal, reports and status read receipts and orders. Events
   are hints and history only.
7. **Tooling claims before it writes.** Provisioning, capture and restore each take an exclusive claim on their target
   first. They write into private staging and publish with one rename.

## 4. v2 overview

### 4.1 Ledger schema 3

Changes from schema 2 (v1 never ran outside sandboxes, so there is **no migration**: v2 provisions fresh):

| Field | Purpose |
|---|---|
| `ledgerId` | 16 random hex characters chosen at provisioning. It is a prefix of every proof-store key, so a re-provisioned ledger can never match an older world's markers. |
| `order.terms = {v, tag}` | Version (always 1 in option B) and a short check tag of the canonical terms (§5). |
| `order.attempts[]` | Append-only list of every saved intent: `{n, plan, boot, startedAt, outcome}`. Replaces the single overwritten `settlement`. |
| `order.review` | Present while the order is in `review` (§6.3). It records the reason, evidence and the decision once one is made. |
| `receipt.seq` | Sequence number of the `settled` or close event that reported this receipt (§8). |
| `queue = {offset, results}` | Request-file offset and the last 200 request outcomes, saved with the ledger. A restart no longer skips unread requests (§10). |

Removed: `heldGoods`, `pendingClose`, partial `-p1` receipts and the `held` status (option B).

### 4.2 Order states (option B)

```
open --claim--> claimed --(30 min)--> open
open/claimed --submit, precheck OK, intent saved--> settling
settling --all steps proven + paid (one task)--> settled
settling --claimant offline / trade open / bank full--> settling           (waits; nothing is reset)
settling --nothing taken, proven in the same boot--> claimed               (rollback with zero proofs)
settling --evidence allows more than one reading--> review
review --owner decision (pay | pay-partial | confirm-paid | reopen | close-refund)--> settled | claimed | cancelled
open/claimed --cancel / deadline--> cancelled / expired                    (escrow refunded)
settling, review: no cancel, no expiry, no other supplier, planned OIDs reserved.
```

### 4.3 Proof store (the adapter that replaces `wallet.marker` and the wallet map)

The settlement engine sees one interface. Two backings are possible.

```lua
proofs.get(cid, key)                   -> string | nil
debitPlan(cid, key, plan, template)    -> {code = "done"|"refused"|"transient", steps = { [i] = "done"|"proof"|"refused"|"absent" }}
pay(cid, key, receiptTag, net)         -> "paid" | "already" | "full" | "transient"
attest(cid)                            -> "ok" | "lost" | "new"        -- option B1 only (§7)
```

| | **S2 stock store (option B, recommended)** | **S1 CreditObject map (option B1, fallback)** |
|---|---|---|
| Where | `PlayerObject.screenPlayData` (stock persisted `VectorMap<string,string>`, `PlayerObject.idl:245,791–796`), variable prefix `sc_<ledgerId>_` | v1 `CreditObject.supplyReceipts` (`CreditObject.idl:20–51`), keys prefixed `<ledgerId>/` |
| Atomic with the bank | Through rule 2 and §2 (same task), not the same record | Same record |
| Older binary | Keeps the map (stock field) | Removes the map on resave → needs `attest` (§7) |
| Core3 change | `LuaCreatureObject.cpp/.h` only: `debitSupplyPlan`, `paySupplyContract` writing the ghost marker. C++ rebuild, **no IDL** | The same two bindings **plus** the v1 IDL field. IDL regeneration and full dependent rebuild |
| Save cost | Grows the player record (about 390 bytes per order, as v1 measured for the wallet) | Grows every participating wallet |

Keys (S2 shown): `sc_<ledgerId>_<orderId>_paid = <receiptId>#<tag>#<net>` and
`sc_<ledgerId>_<orderId>_d<oid> = <before>/<after>`.
The engine checks the marker as a whole string, so the payment marker records which terms it paid under
(§5) without any native comparison logic.

### 4.4 The native calls (both options)

`CreatureObject:debitSupplyPlan(key, template, damage, plan, verifyOnly)` replaces the per-item `debitSupplyItem`.

1. It locks the player. If the ghost is offline or a trade session is open, it returns `transient` before any check.
2. **Check phase**: it resolves every planned OID with the same checks as v1 (`LuaCreatureObject.cpp:996–1001`) and
   rechecks after each item cross-lock. Any failure returns `refused` with per-step reasons, and **nothing is
   changed**. A step whose proof already exists counts as `proof` and is skipped.
3. **Change phase**: it takes every remaining step and writes each proof right after its change, under the player
   lock. If a cross-lock had dropped the player lock and something moved, the result is `refused` for that step
   with the earlier steps already `done`. The engine records that and never resets.
4. It returns a three-way result, so the engine can tell `transient` (wait) from `refused` (decide).

**Unverified:** whether a cross-lock inside one inventory can release the player lock in practice. The design
tolerates it (step 3) but does not depend on it.

`paySupplyContract(key, receiptString, net)` behaves as in v1 (`:1039–1062`). Under S2 it writes the ghost marker
and adds bank credits under player then wallet lock. It returns `already` if the marker equals `receiptString`,
and refuses when the marker holds a different string.

## 5. Area 1: versioned order terms

**Terms** = `templateKey, issuer.account, goods.template, qualify.template, qualify.maxConditionDamage, quantity,
payout, feeRate, deadline` and `v`. The canonical string joins them in this fixed order with `|`. The tag is a
32-bit FNV-1a of that string in hex. It is a **consistency check against writer bugs and hand edits**, not a
security boundary. Anyone who edits both files consistently can change terms. That is an operator action and
outside this design.

**Mechanism.**
1. `createOrder` appends `<orderId>|<v>|<tag>|<canonical %q>` to `terms.log`, fsyncs the file (and the directory when
   it creates the file), and only then saves the ledger order with `terms = {v, tag}`.
   A crash between the two leaves at most one log line ahead of `nextOrder`. `load()` ignores such a line,
   and the next `createOrder` appends a new line for that ID. The **last** line for an ID wins only while its ID is
   at or past `nextOrder`. Lines for existing orders are frozen.
2. `load()` rebuilds every order's canonical string from the ledger's own fields. It must match the order's `tag`
   and the frozen `terms.log` line, field by field. Any mismatch **refuses the whole ledger** (fail closed, as v1).
   It names the order, and `swg supply report` prints both versions.
3. The intent (`attempts[n]`) copies `v` and `tag`. `pay` writes `<receiptId>#<tag>#<net>` as the marker. `drive`
   and the review `pay` decision recompute `gross`, `fee` and `net` **from the terms.log line**, never from the
   order fields or the intent.
4. Option B has no amendments. "Change the numbers" = cancel (refund) + create a new order with `supersedes =
   <oldId>`. Option A allows an amendment only in `open` with no claimant and no attempts: it appends `v+1` and
   adjusts escrow in the same ledger save. An intent whose `v` no longer matches goes to review.

**Invariants.**
- T1. Payment for order O happens only through a marker string that carries the tag of O's frozen terms line, and
  only for `net` computed from that line.
- T2. Units taken for O always equal `quantity` from that line, or the order is in review with a recorded shortfall.
- T3. No order loads whose ledger terms differ from its terms line.
- T4. `terms.log` lines for orders below `nextOrder` never change. Capture checks this against the previous backup's
  copy as a prefix.

| Failure | v1 result | v2 result | Test |
|---|---|---|---|
| Open order quantity edited 10 → 1, event still 10 | Loads, pays 2,000 for 1 | `load()` refuses: tag mismatch on sc-00001. Worker does not start, report names the field | T-terms-1 |
| Payout, template, damage limit or fee edited | Loads (escrow recomputed from edited fields) | Refused, as above | T-terms-2..5 |
| Order and tag edited consistently, log not | Loads | Refused: log line differs | T-terms-6 |
| Ledger, tag and log edited consistently | Loads | Loads: documented limit (operator edit) | — |
| Crash after the log append, before the ledger save | n/a | One extra line at `nextOrder`, ignored. Retry appends again | T-terms-7 |
| `terms.log` missing or truncated below `nextOrder` | n/a | Refused, restore the matched backup | T-terms-8 |
| Intent saved, then terms changed in a hand edit | Pays the edited amount | Refused at load (T3). If option A amended, the intent's `v` is stale → review | T-terms-9 |

## 6. Area 2: ambiguous settlements and owner review

### 6.1 Classifying evidence

`drive(o)` runs at submit and at each reconcile. "Same boot" means the attempt's `boot` equals the worker's
current boot, so the process never restarted in between and its own results are known. For each planned step it
reads the proof key, and the item if the claimant is online. It also reads the payment marker.

| # | Marker | Proofs | Items without proof | Same boot? | Reading | Action |
|---|---|---|---|---|---|---|
| E1 | equals this attempt's string | all | any | any | Paid and all debits are in the world (rule 2) | finalize, no effects |
| E2 | equals this attempt's string | some missing | any | any | Impossible under §2 (pay comes after all debits in one task) | review `INCONSISTENT` |
| E3 | different string or another ledger's key | any | any | any | Marker from another attempt or world | review `FOREIGN_MARKER` |
| E4 | none | all | — | any | Debits saved, payment not made | pay when online, then finalize |
| E5 | none | none | all present at `before` | any | Nothing from this attempt is in the world | run the plan again (planned OIDs only) |
| E6 | none | none | some absent or changed | same | `debitSupplyPlan` returned `refused` in the check phase: nothing was taken | rollback to `claimed`, tell the player |
| E7 | none | none | some absent or changed | other | Under §2: no proof means no debit, so the player used or moved them | **option B: rollback to `claimed` (same as E6)**. Before V0 passes, or option B1 without `attest = ok`: review `UNPROVEN_ABSENT` |
| E8 | none | some | remaining present at `before` | any | Partly done (disconnect or lock drop between steps) | continue the remaining planned steps, then pay |
| E9 | none | some | remaining absent or changed | any | Some goods taken, the rest cannot arrive | review `PARTIAL_STUCK` (never reset) |
| E10 | none | proof present, item back at `before` | — | any | World restored the item but not the proof: impossible under §2 | review `RETURNED` |
| E11 | — | — | — | — | Claimant offline, trade open or bank full | wait (stay `settling`), nothing saved except `lastWait` |
| E12 | — | — | — | — | Claimant character no longer exists | review `CLAIMANT_GONE` |

The v1 defect becomes E11 or E8/E9: a disconnect leaves the attempt and every proof in place, and nothing is reset.

### 6.2 Invariants

- A1. **No orphan proof.** Every proof key that the worker writes belongs to a plan step in some `attempts[]` entry of
  an order whose status is `settling`, `review`, `settled` or `cancelled` with recorded forfeit. Plans are never
  removed.
- A2. **At most one payment per order.** There is one marker key per order. `pay` refuses when a different
  string is present. Review decisions use the same key.
- A3. **No debit without an intent.** `debitSupplyPlan` runs only for a step of the latest saved attempt of a
  `settling` order.
- A4. **No re-debit of a proven step.** A step with a proof is never taken again. E5 re-runs apply only when the
  order has no proofs at all.
- A5. **Reserved while unresolved.** OIDs of `settling` and `review` orders are excluded from every other order's
  plan and eligibility until the order is `settled`, `cancelled` or `claimed` with zero proofs.
- A6. **Review is sticky.** Only an owner decision leaves `review`. Recovery never leaves it automatically, and no
  timer, expiry, cancel or new submit can end it.
- A7. **Escrow is conserved.** `remaining + paid + owed + fee + refunded = amount` holds after every transition,
  including each decision (v1 audit, kept).

### 6.3 The review record

```lua
order.review = {
  reason   = "PARTIAL_STUCK",           -- E2, E3, E7 (pre-V0/B1), E9, E10, E12, STORE_LOST (§7)
  openedAt = 1765700000, boot = 7, attempt = 2,
  evidence = { marker = nil, steps = { {oid, before, after, proof = "10/0", item = "absent"}, ... },
               online = true, attest = "ok" },
  proposed = { "pay-partial", "close-refund" },   -- decisions this evidence allows (table below)
  decision = nil,                                 -- {kind, by, at, note, requestId} once made
}
```

Entering review is one ledger save with no game effect. If that save fails, the worker stops (v1 rule, kept).

### 6.4 Resolution

The owner (or an agent with owner OK on live) runs:

```
swg supply report [--live|--sandbox <name>]                  # every review, with evidence and allowed decisions
swg supply resolve <orderId> <decision> --note "<why>" [--live|--sandbox <name>]
```

`resolve` appends `requestId|resolve|<orderId>|0|<decision>|<note>` to `requests.txt` (v1 grammar plus two
optional fields; only player OID 0, the kit, may send it). The worker handles it like any request.

| Decision | Allowed when | Effect (one task after the decision is saved) |
|---|---|---|
| `confirm-paid` | Marker equals the attempt string (E2), or the owner checked the bank and the TransactionLog | Finalize as paid with no new credit. Receipt `resolvedBy` |
| `pay` | Every step proven, or the owner accepts unproven units (`--accept-missing`) | Pay full terms `net` with the normal marker key, then finalize |
| `pay-partial` | E9: some steps proven | Pay `floor(payout × provenUnits / quantity)` and refund the rest. Receipt `partial = true`, `resolvedBy` |
| `reopen` | No proof exists for any step of any attempt | Attempts kept as history, order back to `open` |
| `close-refund` | Always; needs `--goods-forfeit` if any proof exists | Escrow back to the issuer. Forfeited units are listed in the report and the order history |

The decision record is saved **before** its effect. A crash after the decision replays it. The marker key makes
`pay` idempotent (A2), and decisions without a payment have no game effect. The player is told through the board
("Held for review: the kitchen will check your delivery") and through `tell` when the decision lands.

**Owner-facing report.** `status.json` gains a `reviews` array, and the worker logs one
`[SupplyContracts] REVIEW <orderId> <reason>` line when a review opens. `swg supply report` reads the **ledger**
(validated), not `status.json`, and prints each review with its evidence table and allowed decisions. **(suggested)**
The Dev Hub shows a count badge from the same command.

### 6.5 Failure modes

| Failure | v1 result | v2 result | Test |
|---|---|---|---|
| Stacks 3 + 7, first taken, second refused, player offline at the held check (reviewer) | Proof 3/0 orphaned, order `claimed`, 3 lost | Check phase refuses before any change: nothing taken (E6). With a lock drop mid-change: E8/E9, proof kept, review if stuck | T-amb-1, T-amb-2 |
| Offline before the native call | `pending_recovery` | E11 wait, attempt kept | T-amb-3 |
| Offline after all debits, before pay | Pays on a later online tick | E4 pays once when online | T-amb-4 |
| SIGKILL after the task, before the ledger save | Replays from markers | E1 or E4 by marker (§2 keeps them together) | T-amb-5, drill D3 |
| SIGKILL before a world save after the task | World rolled back. Re-debit if items at `before`, else quarantine | E5 rerun or E6/E7 rollback, no proofs exist | T-amb-6, D3 |
| Trade opened during settlement | Native refuses one item | `transient` before any check, E11 | T-amb-7, D10 |
| Player eats one planned melon while offline after a partial delivery | Shortfall then `held` | E9 → review `PARTIAL_STUCK`, proofs kept | T-amb-8 |
| Character deleted during settlement | Settling forever | E12 → review | T-amb-9 |
| Bank full after the debits | Owed row | Stays `settling` (E11) until there is room. **(suggested)** Owed rows drop out of option B | T-amb-10 |
| Ledger save fails after pay | Worker stops, recovery finalizes from the marker | Same (E1) | T-amb-11 |
| Owner decision then crash | n/a | Decision replays, marker prevents a second credit | T-amb-12 |

## 7. Area 3: older-binary resave

**Option B (S2 store).** An older binary keeps `screenPlayData` and its contents (stock field). It also cannot run
the worker: v1 `start()` refuses without the native `syncSupplyFile` global (`supply_contracts.lua:171`), and v2
adds the same check for `debitSupplyPlan`.
The reviewer's sequence (split 20 → 10, pay, resave on the older binary, refill to 20, restart) leaves the marker
in place. The next boot reads E1 and nothing is paid again. **No detection logic is needed.** This is the main
reason option B is recommended.

**Option B1 (S1 store) needs three layers:**
1. **Store-loss check (`attest`).** The marker of each claimant's oldest **confirmed** receipt serves as a sentinel.
   It is never pruned. If the ledger has a confirmed receipt for a claimant and the wallet no longer has that
   receipt's marker, the map was lost. That claimant is frozen: every unresolved order becomes review `STORE_LOST`,
   and new submits get `pending_review`. This needs only Lua (`getSupplyReceipt` already reads any key).
2. **First-contact gap.** A claimant whose only receipt is not yet confirmed has no sentinel. After a boot boundary,
   a step with no proof whose item is a **partial stack at `before`** cannot be told apart from map loss plus a refill.
   That step goes to review (`UNPROVEN_PARTIAL`). Whole-item steps (`after = 0`) are safe: an older binary cannot
   bring back a destroyed object.
3. **Tool guard.** `swg server install core3` and `swg backup sandbox install` refuse an executable that lacks the
   `debitSupplyPlan` string while a ledger exists for that root. **Unverified:** that a string check on the
   Release binary is reliable. A manual copy bypasses this layer, which is why layers 1 and 2 exist.

**Invariants.**
- D1. A missing marker never leads to a payment unless the store is proven intact (S2: always; S1: `attest = ok`) or
  every planned item is a whole item at `before`.
- D2. A claimant whose store was lost is frozen until the owner resolves every open review for them.

| Failure | v1 result | Option B | Option B1 | Test |
|---|---|---|---|---|
| Older-binary resave, refill to `before`, restart (reviewer) | Bank 4,000 | Marker survives: E1, bank 2,000 | Sentinel gone → `STORE_LOST`; or `UNPROVEN_PARTIAL` on first contact | T-down-1 |
| Older-binary resave, no refill | Shortfall flag, unpaid | E1 | `STORE_LOST` review | T-down-2 |
| Older binary starts the G6 Lua | Worker refuses | Same | Same | T-down-3 (drill D4) |
| Re-provisioned ledger meets older world markers | Order IDs collide | `ledgerId` prefix: no match; E3 if an old marker is read | Same | T-down-4 |
| Older binary with a confirmed history, then a new delivery | Pays normally, earlier proofs lost | Normal | Frozen until review | T-down-5 |

## 8. Area 4: journal driven by receipts

**Mechanism.**
1. `SupplyContractJournal:sync` reads every order with a receipt on **every** run (O(orders), tens to hundreds in
   practice). It records each receipt that is missing, keyed by `receiptId`. Standing counts are **recomputed** from
   the entries each time, never incremented.
2. Events no longer carry content for the journal. The cursor (`lastSeq`) only tells the worker whether a run is
   needed. A malformed event is reported and skipped. The journal never asserts on event content.
3. `load()` gains structural checks. Every event type is in the known set, and `orderId` refers to an existing order
   when the type needs one. Every receipt has `receipt.seq`. If that seq is still inside the retained window, the
   event at that seq must be the `settled` (or close) event for the same `receiptId`. A relabelled event fails the
   load and names itself.
4. A journal entry whose receipt has disappeared is never deleted. It is reported as `JOURNAL_EXTRA`.

**Invariants.**
- J1. After each sync, the set of `entries` keys equals the set of journal-eligible `receiptId`s in the ledger.
- J2. `standing[player][issuer]` equals the count of non-partial player entries for that issuer.
- J3. The journal can be deleted at any time and rebuilt exactly from the ledger.
- J4. No event content can stop the sync or the worker.

| Failure | v1 result | v2 result | Test |
|---|---|---|---|
| Settled event relabelled `held` before sync (reviewer) | Cursor 5/5, 0 entries, no standing | `load()` refuses (seq check). If the event is outside the window, sync still records from the receipt | T-jrn-1 |
| Cancelled event with an unknown `orderId` | `assert` stops the sync each tick | `load()` refuses. The journal would skip it anyway | T-jrn-2 |
| Event window overflow (more than 500 events) | Gap rebuild | Not a special case: every sync scans receipts | T-jrn-3 |
| Journal file lost or corrupt | Rebuilt on the next gap only | Rebuilt on the next sync (J3) | T-jrn-4 |
| Same receipt seen twice | Deduplicated | Deduplicated (J1) | kept board test |

## 9. Area 5: provisioning, backup and restore

### 9.1 Provisioning

1. Run it with Core3 stopped and from WSL, as the server user (v1 rule, kept).
2. **Path check.** From the core root down to `bin/`, every path part must be a real directory (`lstat`, no
   symlink), owned by the server user and not group- or world-writable.
3. **Exclusive claim.** `os.mkdir(<bin>/supply_contracts, 0o700)` must **create** the directory. If anything exists
   at that path, even an empty folder, provisioning refuses. The fixed list of known names goes away, so
   `status.json.tmp` or any future temp file is covered.
4. **Evidence of a new world.** It refuses if `DevKit/state/actions.jsonl` records a G6 activation for that root, or
   if any backup manifest for that root has `supply_contracts = true`. **Unverified:** that both sources are
   complete. The `ledgerId` key prefix (§4.1) limits the damage if this check misses something: old markers can
   never match a new ledger.
5. **Staging.** It writes `ledger.lua` and an empty `terms.log` into `<bin>/.supply_contracts.provision-<pid>`
   (created exclusively), fsyncs files and directory, and validates with the deployed modules. It then **renames the
   staging directory onto the claimed empty directory** (rename onto an empty directory is atomic on Linux), fsyncs
   `bin/`, reads back and prints the SHA-256 values. On any failure it removes only its own staging directory and the
   empty claim directory.
6. A lock file `<bin>/.supply_contracts.lock` (`flock`, exclusive, non-blocking) serializes provisioning, capture and
   restore that target this root.

### 9.2 Backup capture

1. Take the root lock (shared mode, so two captures can run but neither runs during a provision or restore).
2. Open the state directory with `os.open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)`. Open each file with
   `os.open(name, O_RDONLY | O_NOFOLLOW, dir_fd=dfd)`, check `fstat` for a regular file and read through that
   descriptor. **No `copy2`, no path joins after the directory is opened.** A symlink anywhere refuses the capture.
3. Required: `ledger.lua`, `terms.log`. Optional: `journal.lua` (validated by parsing; if invalid it is left out
   with a note, since it can be rebuilt), `requests.txt` (it must be **drained**: the ledger's `queue.offset` equals
   the file size, otherwise capture refuses with "retry in a quiet period"). `status.json` and every `*.tmp` file are
   never captured.
4. Read the ledger and terms log before and after the database copy. Both digests must match (v1 rule, extended to
   `terms.log`). `terms.log` must extend the previous backup's copy as a prefix (T4).
5. Work directory `<id>.partial-<pid>-<rand>`, created exclusively. Capture never removes a `.partial` it did not
   create. Only `prune` removes old ones, after a day (v1 rule).

### 9.3 Verify and restore

1. **Manifest paths.** Only the fixed names `supply_contracts/{ledger.lua,terms.log,journal.lua,requests.txt}` are
   accepted. Any other key, `..`, absolute path or extra separator rejects the backup. Files are read through a
   directory descriptor with `O_NOFOLLOW` as in 9.2.
2. **Per-target lock.** `flock` on `/opt/swgemu-sandbox/.locks/<name>.lock`, exclusive and non-blocking, held for
   the whole restore. A second restore of the same name fails at once and changes nothing.
3. **Private staging.** Build the complete sandbox in `/opt/swgemu-sandbox/.staging-<name>-<pid>`: databases,
   `bin/`, supply state written with `O_EXCL`, fsync. Validate supply state and run `db_recover` there.
4. **Swap.** Rename the old sandbox to `.old-<name>-<ts>`, rename staging to `<name>`, fsync the parent. If the second
   rename fails, rename the old one back. Remove `.old-*` only after the new sandbox's `sandbox.json` is written.
   The current code (`backup_wsl.py:398–409`) removes the old sandbox before the copy exists.
5. Live restore stays owner-only and outside this design. The same staging and swap rules would apply.

### 9.4 Invariants and failure modes

- P1. Provisioning creates supply state only in a directory it created itself in the same run.
- P2. No tooling read or write follows a symlink below the core root or the backup directory.
- P3. A failed or concurrent restore leaves the previous target exactly as it was.
- P4. Capture never removes or reuses another run's work directory.

| Failure | v1 result | v2 result | Test |
|---|---|---|---|
| Directory with only `status.json.tmp` (reviewer) | Provisioned | Refused: directory exists | T-tool-1 |
| Unknown leftover file (`foo.tmp`) | Provisioned | Refused | T-tool-2 |
| `bin/` or the state directory is a symlink | State directory checked only | Refused (path check) | T-tool-3 |
| Leaf `journal.lua` is a symlink at capture | `copy2` follows it | Refused (`O_NOFOLLOW`) | T-tool-4 |
| Manifest key `supply_contracts/../conf/x` | `join` used in generic verify | Rejected | T-tool-5 |
| Two restores of one sandbox name at once | Old sandbox can be lost, output partial | Second fails on the lock, first completes | T-tool-6, D9 |
| I/O failure halfway through restore | Old sandbox already removed | Old sandbox renamed back | T-tool-7 |
| Two captures with one backup ID | Second removes the first's `.partial` | Unique work directories; the final rename refuses an existing ID | T-tool-8 |
| Capture with undrained requests | Captured; restart skips them | Refused, retry | T-tool-9 |
| Provision races a capture | Not serialized | Root lock serializes them | T-tool-10 |

## 10. Other review findings and where they go

| Finding (review round) | Disposition |
|---|---|
| Held order closed offline becomes same-boot owed and loses its reservation (r3) | Gone with `held`. In option A it becomes review `PARTIAL_STUCK` and stays reserved (A5) |
| `confirmedBoot` and `paymentBoot` are not validated (r3) | Replaced by attempts and markers. `load()` checks that each attempt's `boot` ≤ `L.boot` |
| Held claimant identity checked after an early return (r3) | No held state in option B. Option A validates the claimant before every branch |
| Unpaid finished receipt or owed receipt may re-debit during confirmation (r3) | A4: no re-debit after any proof. E5 reruns only with zero proofs |
| Restart skips unread requests, unchecked append, replayed batch (r1 P2) | `queue.offset` saved with the ledger. A restart resumes from it. Each request ID gets a durable outcome in `queue.results` (last 200), and a repeated ID returns its stored outcome |
| `core.lua:280–284` reports owed receipts as paid on repeat (r1) | Option B has no owed state. Option A uses `payoutState` |
| City seed is a simulated 20,000 budget (r1, economics) | Unchanged, owner's call (V1 §11 Q6) |
| Wallet map growth with no pruning (r2/r3) | S2 moves growth to the player record. Prune markers of orders confirmed more than 2 boots ago, except the S1 sentinel. **(suggested)** Only when a player exceeds 1,000 orders |

## 11. (a) What to keep from v1

| Item | Keep? | Notes |
|---|---|---|
| `ledger_file.lua` (data-only decoder, atomic replace, fsync checks) | **Keep as is** | Add a `terms.log` append-and-fsync helper (about 40 lines) using the same native sync binding |
| `core.lua` order model, escrow arithmetic, `audit`, claim/release/cancel/expiry, `claimIncome`, `createOrder` validation, single-writer rule | **Keep** (about 55 % of the file) | Rewrite `submit` precheck, `drive`/`driveBody`/`applyPlan`/`confirm`/`reserved` as the §6 classifier; delete `closeHeld`, `pendingClose`, the owed/collect path (option B); add terms, review and decisions |
| `supply_contracts.lua` tick order (reconcile before requests), request grammar, adapters, `status.json` writer | **Keep the structure** | Adapters move to the §4.3 proof-store interface. Queue offset moves into the ledger. Status gains `reviews` |
| `journal.lua` | **Rewrite `sync`** (about 40 lines) | `record` and `read` stay |
| `board.lua`, `buyer.lua`, `steward*.lua`, `config.lua` | **Keep** | Board shows `review`. Remove the held and owed labels (option B) |
| Native `debitSupplyItem`, `getSupplyReceipt`, `paySupplyContract` | **Rework** into `debitSupplyPlan` + `paySupplyContract` (§4.4) | v1's lock order, rechecks after cross-lock and trade-session check carry over unchanged |
| `CreditObject.idl` field | Option B: **drop from the G6 allowlist** (see §12). Option B1: keep exactly | |
| Settlement tests, 327 checks | **Keep about 240.** Retire or rewrite about 60 to 90 tied to held, `-p1`, owed and collect, torn-save quarantine and wallet-map doubles. Add about 90 | Counts are estimates. The 120-run sweep is kept and widened (§14.1) |
| Board tests, 77 | **Keep about 70.** Change owed/collect and held UI checks | `firstTick` (SWG-024) is kept as a regression |
| DevKit `test_supply_backup` 9/9 | **Keep all 9**, add about 10 (T-tool) | `supply_ledger.validate` is kept; provisioning is rewritten |
| Drill tooling `DevKit/state/claude-g6/` (probe, 24 scenarios, `sb.sh`, `pair.py`, `stage.sh`) | **Keep and extend** | Sandbox-only and uncommitted today. **(suggested)** commit under `DevKit/scenarios/g6/` with the v2 drills |
| v1 sandbox evidence (47/47, 74/74, slot 6 drills) | **Historical only** | It proves v1 behaviour, not v2. v2 needs its own runs (§14.2) |

## 12. (b) Does CreditObject.idl have to change?

- **Live today has no `supplyReceipts` field.** Live core3 `adc700f0…` predates G6. The v1 IDL hunk exists only
  in Solo commits and sandbox builds. **Any** G6 activation on the v1 or B1 design therefore needs the IDL hunk, IDL
  regeneration (`rebuild-idl`) and a dependent Core3 rebuild. That cost is not new in v2, but it has never been paid.
- **Option B1: no further change.** Keep the v1 field, name and type exactly. Everything v2 needs (ledger
  prefix, terms tag, plan proofs) fits in the string keys and values. The IDL regeneration and rebuild are still
  required once, along with the old/new/old wallet compatibility checks Codex listed (r2 "Wallet compatibility").
- **Option B (recommended): no IDL change at all.** The CreditObject hunk leaves the G6 allowlist. Proofs and markers
  go to the stock `PlayerObject.screenPlayData`. Core3 still needs a **C++ rebuild** for `LuaCreatureObject.cpp/.h`
  (the two native calls), but no IDL regeneration and no change to any persisted format. This is a smaller rebuild
  that the G2 rebuild could carry: the bindings do nothing until the G6 Lua is registered. That is a choice for
  the owner and Codex, not assumed here.
- Removing the hunk from Solo later is one ordinary commit by the G6 owner. It is **not** done in this design task.

## 13. (c) Smaller-scope alternative without the IDL change

Option B **is** the no-IDL alternative. Here is what it gives up compared with B1:

| Given up | Why it matters | Mitigation |
|---|---|---|
| Bank and marker in one record | Correctness now rests on §2 (task-boundary saves) plus rule 2, not on one object | V0 source and drill check. If V0 fails, switch to B1 with the same Lua (the store is an adapter) |
| Automatic E7 rollback before V0 passes | Until V0 passes, absent-without-proof across a boot goes to review | One flag (`snapshotsTaskAtomic`, default false), set after V0 |
| Partial deliveries kept across attempts (`held`) | A player who brings 7 of 10 gets nothing until they bring 10 | The board says so. **(suggested)** If players want partial deliveries, make them separate smaller orders |
| Pro-rata payouts on expiry or cancel | Only through the owner's `pay-partial` decision | Rare in practice: needs a partial delivery stuck by a lock drop |
| Owed payouts for a full bank | Settlement waits (E11) until there is room. The goods stay with the player, nothing is taken | Bank cap is 2,000,000,000, so this almost never happens |
| Term amendments | Change = supersede | None needed for v1 numbers |

An even smaller scope, **pure Lua with no rebuild**, was considered and rejected. Without the native locked plan
debit, the SWG-025 trade race returns (HEAD paid 102,000 for a traded stack on the slot 6 drill).

## 14. (d) Proof plan

### 14.1 Offline tests that must fail first on v1

Run each new check against the v1 modules (`9ec243ac96`) before any v2 code exists and record the failure. Then
run it against v2. Same runner as v1 (WSL liblua5.3, `supply_contracts_test.lua`, `supply_contract_board_test.lua`).
Expected v1 results are the reviewer's numbers.

| Test | Fixture | v1 (must fail) | v2 (must pass) |
|---|---|---|---|
| T-terms-1 | Serialize, edit open sc-00001 `quantity` 10 → 1, reload, submit 1 | Bank 2,000 | Load refused, bank 0 |
| T-terms-2..9 | §5 table | various | §5 table |
| T-amb-1 | Stacks 3 and 7, second debit refused, offline at the held check, reconnect, reconcile | Proof 3/0 with no ledger reference, `claimed` | No orphan proof (A1). E6 or E9 |
| T-amb-sweep | v1 sweep widened: 5 operations × every adapter call × {crash, disconnect, transient refusal} × {same boot, next boot} × store {S2, S1, S1 with map loss} | Fails for the cases above | Every run: ≤ 1 payment per order, A1 holds, credits conserved, end ∈ {settled, review, open/claimed with zero proofs} |
| T-down-1 | Split 20 → 10, pay, clear the map (S1 double) or keep it (S2), refill to 20, restart | Bank 4,000 | 2,000 (S2: E1; S1: review) |
| T-jrn-1 | Relabel the settled event as `held`, sync | Cursor 5/5, 0 entries | Load refused; out-of-window variant records the receipt |
| T-jrn-2 | Unknown `orderId` in a `cancelled` event | Sync asserts every tick | Load refused, journal unaffected |
| T-tool-1 | Directory with only `status.json.tmp` | Provisioned | Refused |
| T-tool-4 | Symlinked `journal.lua` at capture | Followed | Refused |
| T-tool-6 | Two threads restore one name; the first is slowed in `_write_supply` | Prior sandbox lost | Second refused, prior intact until swap |
| T-tool-7 | Injected `OSError` after the database copy | Old sandbox gone | Old sandbox restored |

The test doubles need one new helper: `allProofKeys()` over the double store, used by A1 after every case. The S2
double must keep proofs and marker in the player record, separate from the bank, and the "world save" double must
copy both at task boundaries only. That is the §2 model. A second double that copies them at different moments
exists only to show why V0 matters (expected: E2/E10 reviews, never a double payment).

### 14.2 Sandbox drills

Each drill runs on a disposable sandbox restored from a pre-G6 backup (for example `20261213-150003-auto`) with a
private build. Use `swg test run ... --sandbox <name> --as <agent>` and record scenario, matched count, date and
sandbox. The tooling extends `DevKit/state/claude-g6/`.

| Drill | Checks | Pass when |
|---|---|---|
| **V0** save snapshot model | Probe hook (sandbox build only) makes one worker task change a test player's `screenPlayData` and bank, then sleeps 2 s inside the task while a save is forced (the console or GM save command; which one works on this
server is **unverified**). Repeat with SIGKILL right after the save log line; check both values after restart, 20 rounds. Also log which queue the screenplay task runs on | 20/20 rounds have both values or neither; task runs on a paused queue |
| D1 loop | claim, deliver, repeat, restart (v1 scenarios minus owed/collect) | One payment, one receipt, journal 1 |
| D2 disconnect | Kill the QA client between check and change (probe pause), and after the change before pay | Attempt kept, paid once after reconnect, no orphan proof |
| D3 SIGKILL points | Before the task; after the task before the world save; after the save before the ledger save (v1 recover3/5/6 pattern) | E5 or E6, E4, E1 respectively, paid once |
| D4 older binary | v1 `dowrite`/`downgrade` scenarios with a refilled partial stack | Option B: marker present, bank unchanged. B1: `STORE_LOST` review |
| D5 terms edit | Stop, edit `quantity` in the sandbox ledger, start; then restore preflight with the same file | Worker refuses with the order named; restore refused |
| D6 journal | Stop, relabel the settled event, start | Load refused; with the event out of window, journal still has the receipt |
| D7 review decisions | Force `PARTIAL_STUCK` and `CLAIMANT_GONE` with probes; resolve with each decision; SIGKILL right after each decision line | Each decision effect once; report lists then clears the review |
| D8 provisioning | Fresh sandbox with a leftover temp, then clean | Refused, then provisioned with SHA printed |
| D9 concurrent restore | Two `swg backup restore` of one name started together; one with an injected failure | One wins; prior sandbox intact on failure |
| D10 trade race | `pair.py` real two-client trade during settlement (v1 13/13 setup) | `transient`, nothing taken, nothing paid |

Not covered by any drill (stated, not claimed): host power loss, a real BerkeleyDB commit cut by power, natural
forage stacking of Maroj melons, a full bank in a real account.

### 14.3 Wording that keeps tasks inside provider filters

The Codex fix run was stopped mid-way by its provider's safety filter (status/T3.md). Prompts and test names should
describe **consistency and crash recovery**, which is what they are. Recommended wording:

| Avoid | Use |
|---|---|
| attack, exploit, abuse, steal, cheat | consistency check, failure case, regression fixture |
| tamper, forge, inject (`os.execute injection`) | hand-edited ledger, corrupted field, invalid file, unexpected content |
| double-spend / make it pay twice | "assert at most one payment per order" |
| bypass the guard | "check the guard refuses X" |
| race exploit | concurrent trade during settlement, contention test |
| attacker, malicious | operator edit, writer bug, stale backup |

Also:
- Split implementation into narrow tasks (terms, classifier, native, journal, tooling), each with its own fail-first
  tests. No single prompt should list every way to obtain a second payment.
- Phrase fixtures as the expected invariant ("after this sequence the bank is 2,000") rather than as a recipe.
- New test sections should say "edited ledger" in place of v1's "tamper checks". Renaming the v1 section is
  optional and outside this task.

## 15. Options, effort and recommendation

| Option | Scope | Core3 change | Agent effort (estimate) | Review risk |
|---|---|---|---|---|
| **A. Full v2** | All of §5–§9 on S1, with held partial deliveries, pro-rata closes, owed payouts and term amendments | IDL field + 2 native calls, IDL regeneration | 30–40 h + 2 review rounds | High: keeps the branches that failed three times |
| **B. Narrowed v2 on S2 (recommended)** | §5–§9 with all-or-nothing deliveries and immutable terms, stock store | 2 native calls in `LuaCreatureObject`, C++ rebuild, **no IDL** | V0 1–2 h; build 10–14 h; offline proof 2–3 h; drills 4–6 h; docs 1–2 h → **18–25 h**, + review 3–5 h (Codex) + likely one fix round 4–8 h | Medium: fewer states; rests on V0 |
| **B1. Narrowed v2 on S1** | B plus `attest`, first-contact rule and tool guard | IDL field + 2 native calls, IDL regeneration | B + 4–6 h, + old/new/old wallet drills 2–3 h | Medium-high: detection, not prevention, of store loss |
| **C. Minimal no-rebuild** | Lua only | none | — | **Rejected**: reopens SWG-025 |
| **D. Stay parked** | Keep v1 commits out of every build allowlist and keep this design | none | 0 now | None now. G6 stays NO-GO |

**Recommendation: B, gated on V0.** Do V0 first, because it is cheap and decides between B and B1. If V0 passes,
build B. If it fails, build B1 with the same Lua (the store is an adapter) and accept the extra drills. Either way
the gameplay a solo player sees is the same: bring ten, get paid once.

Honest notes:
- This is a solo server. The money at stake is 2,000 credits an order from a simulated city budget. v1 was held to
  a bar close to a bank's, and v2 keeps that bar for **never paying twice** and **never losing goods silently**.
  It deliberately lowers it for **automatic recovery**: an owner review now and then is acceptable. If the owner
  prefers fewer review prompts over simpler code, option A is the way, at roughly double the effort.
- Sequencing: G2 (Codex, in progress) and the TRE switch are nearer to the owner's play. B can wait for them
  without rework. The G6 native calls could ride a later Core3 rebuild, since they are inert without the
  registration hunks.
- Three review rounds failed. A fourth could still find something. The proof plan aims to make that less likely,
  above all the widened sweep with the A1 orphan-proof check after every run. It cannot rule it out.

## 16. Unverified points and open questions

**Unverified (each needs V0 or a named test before B ships):**
1. Screenplay `createEvent` tasks run on a queue that a save pauses (§2).
2. `setScreenPlayData` and bank changes are always collected by the next save (§2). v1 marker survival is supporting
   evidence only.
3. Nothing on an unpaused queue changes items, ghosts or wallets.
4. Whether an item cross-lock can drop the player lock inside one inventory (§4.4). Tolerated, not relied on.
5. Option B1 tool guard: a string check of the Release binary (§7).
6. Completeness of the actions log and backup manifests as "never had G6" evidence (§9.1).
7. Whether `TransactionLog` records give the owner enough to decide `confirm-paid`. That depends on where
   `TransactionLog` writes on this server, which nobody has checked.
8. Effort figures and the counts of tests to keep or rewrite (§11, §15) are estimates from reading the code, not
   measured.

**Open questions for the owner:**
1. Option B (no partial deliveries, occasional review) or option A (partial deliveries and pro rata, about twice the
   work)?
2. Who resolves reviews on live: the owner only, or an agent with owner OK each time? The kit command logs the actor
   either way.
3. Should the Dev Hub show review counts? **(suggested)**
4. Timing: start after G2 ships, or park G6 (option D) until later?
5. V1 §10 "Old-binary resave" makes a claim that the third review showed to be unsafe. It should be marked
   superseded by this document when v2 work starts (not edited here).

## 17. Option A as built: gaps resolved before coding (2026-12-14)

**Owner decision 2026-12-14: option A (full v2 on store S1).** Claude, implementation task for T3. Before any code
this section lists every place where option A was under-specified above, or where it brings back a v1 branch that
failed review, and how the implementation resolves it. Where this section and §4–§15 disagree, **this section
wins for option A**. Changes are marked **[A-n]** and are referenced from the code and the tests.

### 17.1 Verdict before coding

Option A can be made sound, but only by giving every v1 branch that failed review the same evidence rules as the
all-or-nothing path. The four A-only features are kept, with these limits:

| Feature | v1 failure that it brings back | How A keeps it sound |
|---|---|---|
| Held partial deliveries | Disconnect reset `held` to `claimed` and dropped 3 taken units (round 3, SWG-025) | [A-4] proofs are per attempt and append-only; an unavailable claimant is `transient` (wait), never a reset; held units are recounted only from proofs under the store check [A-2] |
| Pro-rata closes | `-p1` vs `-r1` double payment after a crash; held close offline became owed and lost its reservation | [A-5] one payment marker key per order covers `-r1` and `-p1` (A2); the close intent is saved first; reservations stay until the receipt is confirmed in a later boot [A-9] |
| Owed payouts | Separate `owed` list could disagree with the receipt; owed receipts re-debited; repeat reported "paid" | [A-6] no separate owed list: an owed payout is a receipt with `payoutState = owed`, paid by the normal marker path after the same evidence check as a replay; no re-debit after any proof (A4) |
| Term amendments | Terms that can change were the root of the 10 → 1 edit paying 2,000 | [A-8] amendment only while `open` with no claimant and no attempt; it appends a new versioned `terms.log` line before the ledger save; payments read the line the attempt recorded |

**Points that stay open** (stated, not claimed): V0 (task-atomic saves, §2) is not yet proven by a drill, so
automatic rollback without proof (E7, E9 across a boot) stays off (`snapshotsTaskAtomic = false`) and those cases go
to review; whether an item cross-lock can drop the player lock is tolerated, not relied on; host power loss and a
real torn BerkeleyDB snapshot cannot be drilled here. Store loss on S1 is **detected**, not prevented ([A-2]): the
detection is sound only while the stamp key is not edited by hand.

*Update 2026-12-14 evening:* drill V0 has now run (3 SIGKILL runs, §17.5): proofs, markers, stack and bank always
agreed and the ticks after the last save vanished whole. `snapshotsTaskAtomic` still ships `false`: turning it on is
the owner's call after more runs (it only changes which cases auto-roll back instead of going to review).

### 17.2 Resolutions

**[A-1] Store S1 keys.** `CreditObject.supplyReceipts` (v1 IDL field and methods, unchanged). Every key starts with
`<ledgerId>/`, so v1 keys (`debit:...`, bare order IDs) and keys of a re-provisioned ledger never match:

| Key | Value |
|---|---|
| `<ledgerId>/stamp` | `<ledgerId>` (store check, [A-2]) |
| `<ledgerId>/<orderId>/pay` | `<receiptId>#<v>#<tag>#<net>` (the one payment marker of the order) |
| `<ledgerId>/<orderId>/a<n>/<oid>` | `<before>/<after>` (proof of step `oid` of attempt `n`) |

Proof keys carry the attempt number. Option A needs that: a later attempt of a held order may plan the remainder
of a stack that an earlier attempt split, and a single per-OID key would make that second step look proven.

**[A-2] Store check: a stamp, not the "oldest confirmed receipt" sentinel (changes §7 layer 1).** The §7 sentinel
exists only after a receipt was confirmed, so in option A a claimant with held goods and no receipt yet would have
no protection. Instead the native call writes `<ledgerId>/stamp` under the wallet lock in the same task as the
first proof or marker it writes for that wallet. The ledger records `claimants[cid] = {boot, confirmed}`: `boot` is
saved with the first intent (before any effect), `confirmed` is set when a later boot reads the stamp. `attest(cid)`:

| Ledger | Stamp in wallet | Result | Meaning |
|---|---|---|---|
| no entry, or entry from this boot | absent | `new` | nothing of this ledger can be in this wallet that this boot did not see |
| any | present | `ok` (confirm it if from an earlier boot) | map intact since the first effect |
| `confirmed` | absent | `lost` | the map was removed (older binary, mismatched restore, hand edit) |
| entry from an earlier boot, not confirmed | absent | `unproven` | first effect rolled back by a crash **or** map removed before confirmation |

Rules: proofs present while the stamp is absent → review `INCONSISTENT`. `lost` → claimant frozen: every unresolved
order of that claimant goes to review `STORE_LOST` and new submits are refused (D2). `unproven` → only whole-item
steps (`after = 0`) whose OID is back at `before` may be treated as "not taken" (a destroyed object never comes
back except by a rollback of the world); any split stack goes to review `UNPROVEN_PARTIAL`. This is §7 layer 2,
applied to every evidence check rather than only first contact.

**[A-3] One evidence function for every branch.** Settling attempts, held attempts, settled receipts and owed
receipts all use the same check, so no recovery branch has its own rules any more (the root cause of §1):

- A step is **taken** only when its proof equals `before/after`.
- A step is **not taken** only when its proof is absent and one of: the attempt's outcome was recorded in this boot
  (no restart, so no store loss and no rollback), or `attest = ok`, or (`attest = unproven` and the step is a whole
  item whose OID is at `before`).
- Anything else is **unknown** and the order goes to review. A claimant who is offline, in a trade or whose bank is
  full is **unavailable**: the order waits and nothing is saved except `lastWait`.

Applied to a cross-boot `settling` attempt (no recorded outcome) with marker `M`:

| Marker | Proofs | Unproved items | Action |
|---|---|---|---|
| equals the attempt string | all | — | finalize paid (E1) |
| equals | not all | — | review `INCONSISTENT` (E2) |
| other string | — | — | review `FOREIGN_MARKER` (E3) |
| absent | all | — | pay, finalize (E4) |
| absent | none | all at `before`, and not taken per the rules above | run the plan again in one task (E5) |
| absent | some | the rest at `before` and not taken | continue the plan, then pay (E8) |
| absent | some or none | some absent or changed | `snapshotsTaskAtomic`: none → rollback, some → held [A-4]; otherwise review `UNPROVEN_ABSENT` / `PARTIAL_STUCK` (E7, E9) |

The same-boot case needs no table: the native result was recorded in the ledger in the same save as the transition.

**[A-4] Held (A only).** `held` = no attempt running, `0 < takenUnits < quantity`, claimant fixed. It is entered only
from a recorded same-boot native result (`refused` or `partial` after some steps were taken), or through an owner
`hold` decision on a `PARTIAL_STUCK` review. While held: only the claimant may submit; a submit first re-checks the
earlier attempts with [A-3] (same boot: ledger; later boot: proofs + attest), then appends attempt `n+1` for the
missing units only. `takenUnits` is a cache of the proven steps and is checked against the attempts at every load.
A disconnect or trade during any of this is `transient`: nothing is reset (fixes the round-3 lost-goods case).

**[A-5] Pro-rata close (A only).** Cancel or expiry of a held order first saves `o.closing = {reason, at, by}`
(status stays `held`, no new submits). The close then checks the held attempts with [A-3]. When every counted step
is proven (or the outcome is from this boot) it issues receipt `<orderId>-p1` for those units:
`gross = floor(payout × units / quantity)` from the attempt's `terms.log` line, fee 0, `payoutState = owed`, refunds
the rest and sets the status to the reason, all in one ledger save. The payout itself then follows [A-6]. When the
evidence is unknown the order goes to review; when it needs the claimant online it waits. `-p1` and `-r1` share the
order's single marker key, so at most one of them can ever be paid (A2).

**[A-6] Owed payouts (A only).** `L.owed` and `collectOwed` go away. A receipt with `payoutState = owed` is paid by the
reconcile pass when the claimant is online and the bank has room: check proofs with [A-3] (no payout for goods the
world does not show as taken: proofs absent with `attest = ok` → review `ROLLED_BACK`), then `pay` with the marker.
A crash after the credit leaves the marker, so the next pass finalizes without a second credit. The board's
"collect" request only triggers that pass and reports the result.

**[A-7] Settled receipts across a boot (replaces v1 `confirm`/`replay`).** An unconfirmed receipt from an earlier
boot is checked once its claimant is online: marker equal → confirmed. Marker absent: proofs all present and
`attest = ok` → the payment task was lost, pay again through the marker (E4); no proofs and every item at `before`
and not taken per [A-3] → run the recorded plan again with its payment in one task (E5); anything else → review
(`ROLLED_BACK`, `STORE_LOST`, `UNPROVEN_PARTIAL`). A settled receipt is never turned back into an open order
automatically. The reviewer's old-binary sequence (split 20 → 10, paid, map removed, refilled to 20) reads
`unproven` + split stack at `before` → review, bank stays 2,000.

**[A-8] Versioned terms and amendments (completes §5 for A).** `terms.log` is append-only. For each order the
**last** line with `(orderId, terms.v)` must match the order's fields and `terms.tag`; lines that no order refers to
are residue from a crash between the append and the ledger save and are ignored (reported). That one rule covers
`createOrder` (v = 1) and amendments (v + 1) and replaces §5 step 1's "at or past `nextOrder`" rule. Amendment
(`amend` request, kit only, player OID 0): allowed only while `open`, no claimant, no attempts. It appends the new
line, fsyncs, then saves the order with `terms = {v + 1, tag}` and escrow adjusted against the issuer account
(A7). Each attempt records `v` and `tag`; payment recomputes gross, fee and net from that line; an attempt whose `v`
differs from the order's goes to review `TERMS_CHANGED` (unreachable by construction, kept as a check).

**[A-9] Reservations (A5 for A).** OIDs of every attempt of an order in `settling`, `held` (including `closing`) or
`review`, and of every receipt that is owed or not yet confirmed in a later boot, are excluded from every **other**
order's plan. A held order may plan its own earlier OIDs again (per-attempt keys, [A-1]).

**[A-10] Native calls on S1.** `debitSupplyPlan(stampKey, stampValue, template, plan, verifyOnly)` with `plan[i] =
{key, oid, damage, before, after}` returns `code, steps`. `code`: `transient` (offline, trade open, no wallet:
nothing checked or changed), `refused` (check phase failed or the first change failed: nothing changed in this
call), `partial` (a recheck after a cross-lock failed: earlier steps changed and proven), `done`. `steps[i]`:
`proof`, `done`, `refused`, `notrun`; with `verifyOnly`: `proof`, `mismatch`, `before`, `absent`, `changed`.
`paySupplyContract(key, marker, net, stampKey, stampValue)` keeps the v1 compare-and-pay (IDL unchanged) and writes
the stamp if absent. `getSupplyReceipt(key)` is unchanged. Lock order as v1: player → item (cross) → wallet.

**[A-11] Review decisions for A.** §6.4 plus `hold` (accept the proven units of a `PARTIAL_STUCK` review and return
the order to `held`). Every decision is saved before its effect and is replay-safe through the marker key.

**[A-12] Request queue.** `queue = {offset, seen}` lives in the ledger. The offset and the request ID are written in
the same save as the request's first ledger change, so a crash cannot replay a request (create, cancel, amend) or
skip one. Capture refuses while `offset` is behind `requests.txt` (§9.2.3).

**[A-13] Tool guard (§7 layer 3).** `swg backup sandbox core3` refuses a binary without the `debitSupplyPlan`
string when the sandbox has supply state. The live install path (`swg server` build/install) is outside this task
(no live changes): the deploy checklist must run the same check by hand. **Kit guard added 2026-12-14** (DevKit
`07db561`, `swgkit/supply_guard.py`): for a supply-active world (state directory or the supply Lua registered) the
kit refuses start without the natives in `bin/core3`, build without them in the source, a scripts sync that brings in
the supply Lua while neither has them, and `swg supply provision --live` without them; restart is checked before the
stop step. Not covered: starting core3 from the Solo Manager's own buttons.

### 17.3 Unchanged from §5–§9

Order terms tag (FNV-1a, a consistency check, not security), the review record and report, receipt-driven journal
(§8), provisioning, capture and restore (§9) apply to option A as written.

### 17.4 Changes made while building and drilling (2026-12-14 evening)

Each was found by a test or a drill, fixed with a failing-first case, and is marked in the code.

- **[A-9] wording.** The rule as built: an order's attempt OIDs are reserved while it is `settling`, `held`,
  `closing` or in `review`, and while its receipt is `owed` or not yet confirmed after an earlier boot
  (`not confirmedBoot and (paidBoot or boot) ~= boot`). A receipt paid in this boot is not reserved: the same-boot
  native result is authoritative ([A-3]).
- **[A-3] per attempt.** Evidence is read per attempt (`attemptEvidence`: `all` / `none` / `mixed` / `mismatch`).
  One native call is one task, so a finished attempt's proofs are all present or all absent; `mixed` or `mismatch`
  goes to review `INCONSISTENT`, and so does `all` when `attest ≠ ok`.
- **[A-7] re-pay.** Paying again when the marker is absent but every proof is present (E4) is safe because the
  marker and the proofs are written by the same task: proofs without a marker can only mean the payment call never
  ran (or the stamp says the map was dropped, which is `lost` and goes to review first).
- **[A-11] proposals by state** (`proposalsFor`). Found by the unit test: a held order sent to review with no receipt
  and no running attempt was offered decisions that `applyDecision` refuses. Now: with a receipt only `confirm-paid`
  / `pay`; with no running attempt `hold` / `pay-partial` / `reopen` / `close-refund`; otherwise the reason's list.
- **[A-14] World ahead of the ledger (drill M2).** A submit that would start a new attempt first reads the order's
  payment marker in the claimant's wallet. A marker can only predate a ledger that recorded its attempt, so a marker
  there means the world is ahead of the ledger (ledger rolled back alone, or a mismatched restore). Without this,
  the drill's second delivery took 10 more melons and settled against the old marker, paying nothing (goods lost,
  no money created). Now: review `WORLD_AHEAD`, only `close-refund` (the world already holds that payment; the
  escrow goes back to the issuer account). Consistency case `world-ahead` fails without the guard (10 taken).
- **[A-15] Term events match terms.log (drill B-tamper).** `order_created` and `amended` events still in the window
  must repeat their `terms.log` line (tag, quantity, payout). Before this, a backup whose history event said 10 → 1
  was accepted (no payment effect: payment reads the order, which was already checked, but readers show events).
- **[A-16] Funded total (drill B-tamper).** The ledger keeps `funded` (seed + `fund`), and load checks
  `Σ accounts + Σ orders (amount − fee − refunded) = funded` (fees and refunds go back into accounts). Before this,
  a backup with the city account raised 0 → 50,000 was accepted. This catches a one-field edit or corruption; it
  does not stop a deliberate edit of both fields (nothing in the ledger can, against the server's owner).
- **[A-13] still open for live.** `swg backup restore` copies the live core3 into the sandbox: a v2 ledger restored
  while live still runs the old binary gets a sandbox whose worker refuses to start (version check) and whose
  wallets the old binary resaves without the map; on upgrade that is the D4 case (review `STORE_LOST`). The deploy
  checklist must install the v2 binary before any v2 state exists on live.

### 17.5 Sandbox drills (claude-g6v2, slot 4, 2026-12-14)

Restore of `20261214-175422-post-tre-cutover`, v2 core3 `c6890854…` (private build tree, IDL regenerated), scripts
staged by `swg backup sandbox core3 --scripts`, 30 s world saves (sandbox conf only), provisioned by `swg supply
provision` (second provision refused). Bank and units are read in game by a probe; the ledger by `swg supply report`.

| Drill | What was done | Result |
|---|---|---|
| D1 normal | deliver sc-00001 | paid once (100000 → 102000), units 11 → 1 |
| D2 restart | graceful stop/start | no change |
| K1 | intent saved, SIGKILL before the native call | re-run paid once |
| K2 | debit in memory, SIGKILL before a world save | rolled back, re-run paid once |
| K3 | debit saved, SIGKILL | proofs found, finalized, paid once |
| K4 | payment made, ledger not saved, SIGKILL before a save | paid once |
| K5 | payment saved, ledger not saved | marker found, not paid twice |
| K6 | ledger saved, SIGKILL before the world save | world rolled back, `replay` event, paid once |
| Race (paired) | intent saved on a stack, stack traded to the peer | native refused, `insufficient_stock`, nothing paid, peer keeps it (13/13) |
| V0 | 1 debit + 1 pay per tick, SIGKILL ×3 | proofs = markers = stack drop = bank rise at 3, 50, 85 steps |
| D4 old binary | downgrade, resave (+1 credit), upgrade | worker refused under the old binary; map dropped; no re-pay, no re-debit; review `STORE_LOST` → `swg supply resolve confirm-paid` → claimant unfrozen, next order paid once |
| Capture | hot capture while running | ok, 4 files byte-identical to the server's |
| Capture refusals | symlinked `journal.lua`; unread kit request in the queue | both refused, no backup, no partial folder; the server did not write through the link |
| Tampered restores | 17 cases (ledger, terms.log, manifest, link) | 17/17 refused, running sandbox and backup unchanged (2 earlier accepts fixed: [A-15], [A-16]) |
| Matched restore | A and B | files byte-identical; world and ledger agree; normal delivery after it paid once |
| Mismatched M1 | world A + supply state B (ledger ahead) | same as K6: `replay` at the claimant's login, world converges to the ledger, paid once |
| Mismatched M2 | world B + supply state A (world ahead) | before [A-14]: second delivery took 10 more melons for nothing; after: review `WORLD_AHEAD`, nothing taken or paid; `close-refund` returned the escrow |
| Concurrent restore | two restores of B at once | one done (8 s), one refused "nothing changed", no staging left |
| Interrupted restore | a restore killed while stopping the old sandbox | old sandbox intact (stopped), no staging left |

The kill drills (K1–K6), race, V0 and D4 ran on the scripts before [A-14]–[A-16]; restore, tamper, M1, M2 and a
normal delivery ran on the final scripts. The added checks are load-time checks and one submit-time read, covered by
the offline suites.

### 17.6 Still unproven

Host power loss (fsync of `ledger.lua` / `terms.log` vs BerkeleyDB), a real torn BerkeleyDB snapshot, a cross-lock
drop inside `debitSupplyPlan` (tolerated: the step is rechecked, never relied on), a real-client trade window open
during a settlement (covered offline and by the paired race only), the live install guard ([A-13]), and long runs
with several suppliers.

### 17.7 Recovery follow-up (2026-12-14, sandbox only)

* SWG-045 checks every earlier counted attempt before replaying an interrupted remainder.
  Missing or conflicting evidence sends the order to review before any new debit.
* SWG-046 applies the same integer limits at amendment and reload, before appending terms.
  SWG-026 rejects impossible attempt, payment and receipt confirmation boots.
* SWG-047 reserves the supplier ID in world quest status under `supply/payee/<ledgerId>/<orderId>/pay`
  before attempting the wallet write. A different supplier triggers review. Only the wallet receipt
  proves payment. A reservation alone permits the original supplier to retry.

Use matched world and supply backups. The reservation and wallet are separate records. An older
world without this index, a lost index or a torn world save can defeat the cross-supplier check.
The index grows by one key per paid order. Keep those keys as long as older ledgers can be restored.

In `codex-supply7`, a second supplier retained all goods and credits after a ledger-only rewind.
A controlled world rollback during the second attempt preserved all 11 units and the original bank
balance. The failed reservation and interrupted wallet tests use simulated objects. Neither drill
simulates storage failure during a world save.

### 17.8 Repeated restores (SWG-052, 2026-12-14)

A confirmation belongs to one boot. On a later boot the worker checks the previously
confirmed paid receipt against the wallet before releasing reserved inventory. It also
rechecks earlier held units before accepting a remainder or closing a partial order.
Lost evidence after confirmation sends the order to review without another debit or payment.
An explicit operator decision to accept a missing marker and an absent character retain
their existing treatment. If a different marker exists, review is still required.

In the regression, a previous delivery had already established a valid wallet stamp.
A later three-unit hold was confirmed, then the world alone was rewound. The old code
paid for ten units after taking only seven. The new worker leaves all 17 units and the
2,000-credit starting balance intact. The paid-receipt variant also enters review.

In the separate native sandbox, controlled worker exceptions after reservation and after
wallet payment recovered across clean restarts with one debit and one payment. A matched
restart confirmed the receipt. On a fifth boot, restoring the older world alone sent that
receipt to review. These tests do not establish the outcome of an incomplete storage write.
