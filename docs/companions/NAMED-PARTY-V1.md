# One named companion party

Call the companions you want and choose their roles in each device's **Behavior** window. Then use chat.

| Command | Effect |
| --- | --- |
| `/companion party save Dunes` | Replace this character's one preset with the 1–10 companions currently out. An empty save keeps the previous preset. |
| `/companion party list` | Show saved members, fighting mode, tanking and healing. |
| `/companion party recall Dunes` | Call available members and reapply saved settings, including to members already out. The name is optional. |
| `/companion party delete Dunes` | Forget the preset. Leave current companions and group alone. |

Names accept 1–24 ASCII letters, digits, underscores or hyphens. Matching ignores case.
Use recall after travel or login to reapply the snapshot. There is no automatic summon.
Recall adds to the current group. It never removes a friend or an unrelated pet. Each call
checks group capacity and follows normal pet restrictions, including outdoor delays.
Wait for completion before traveling. A zone change or logout can end the queue.
For dismissal use `/companion store <name>` a second apart or repeat `/companion store all`
if the shared cooldown blocks a store. Check `/companion status` for the active fighting mode.

## Storage and deployment

The leader's PlayerObject holds one versioned screenplay value under
`account_companion` / `party_v1`. Entries carry character OID, first name, fighting mode,
leash, tank, specials, heal, rest, loot and gather. Recall matches the OID to a current
account companion device and checks both saved and pending character tables for this
account and galaxy. A name alone never selects a replacement. Restoring updates that
alt's normal behavior settings and the active AI cache. Core3 needs a rebuild.
No IDL, database migration, client asset or new command registration is required.

## Verification on 2026-12-13

Disposable `codex-g2`, slot 5, backup `20261213-150003-auto`. Core3's scratch unit runner
used the sandbox binary for `NamedCompanionPartyTest.*` (4/4, run 185505). Scenarios used
`swg test run <file> --sandbox codex-g2 --as codex` with temporary JSON outside DevKit.
The run prefixes below identify the recorded evidence in DevKit state.

| Run | Checks passed | Observation |
| --- | ---: | --- |
| 185005 g2-prepare | 3/3 | Tatooine and both datapad devices |
| 185140 g2-save | 10/10 | Empty save refused, two calls, Defensive saved and listed, changed to Passive, stored, safe logout |
| 185522 g2-restart | 3/3 | Both saved roles survived a server restart, then the active setting changed to Passive |
| 185526 g2-relog | 8/8 | Fresh login, Passive before recall, both summoned, Defensive confirmed in Behavior |
| 185603 g2-travel | 8/8 | Changed to Passive, traveled from Naboo to Tatooine, recalled both, Defensive confirmed in Behavior |
| 185540 g2-friend | 14/14 | Ordinary second player joined first, read group loot after recall and confirmed disband |
| 185657 g2-busy | 4/4 | Brawler still logging out, skipped by name, medic joined with Aggressive restored |
| 185714 g2-missing | 7/7 | Temporarily changed the sandbox brawler's galaxy, verified skip and medic restore, wrong-name protection, delete and empty list, then restored galaxy |

Selected runs total 57/57. Earlier attempts included 5 passes and 4 failures while both new alts
were finishing logout, 7 passes and one unconfirmed relog result from interleaved client output,
and an initial paired registration exit before assertions. All were rerun. Before the restart,
the first travel run passed 8/8 and the first completed friend run passed 15/15 including new-player setup.
The final build added a delayed-call capacity check and avoided repeated roster queries while waiting.

Coverage limits include a full 20-player group (unit boundary only), non-GM outdoor delays,
a second fully connected session on the same account, and actual character deletion.
The busy and missing fixtures cover the in-world and absent-roster branches without deleting an alt.
