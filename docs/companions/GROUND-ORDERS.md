# Ground companion orders

SWG-076 · Private test build · December 15, 2026

Call companions from your datapad or with `/companion call <name>`. These orders apply to your active account companions in the same ground zone, including those already fighting. They leave other players, ordinary pets and space crew alone.

| Command | What happens |
|---|---|
| `/companion orders` | Show each companion's current order, distance in metres and formation. |
| `/companion hold` | Stop where you are and stop attacking. The catch-up timer won't pull companions away. Nearby medical support continues. |
| `/companion retreat` | Withdraw toward the owner and stop attacking, even while the group fights. Remain withdrawn until another movement or attack order. |
| `/companion regroup` | Follow the owner and resume the usual Behavior settings. An aggressive companion can immediately help in an ongoing fight. |
| `/companion focus` | Select an enemy first. Eligible companions prioritize it, including passive companions. The enemy must be attackable, in sight and within each companion's configured range from the owner. An invalid target leaves the existing order intact. |
| `/companion formation wedge` | Follow in pairs diagonally behind the owner. |
| `/companion formation column` | Follow in single file, spaced three metres apart. |
| `/companion formation off` | Resume ordinary follow spacing. |

Formation changes affect follow spacing outside combat. They leave hold, focus and retreat in place. Reissue the formation after changing the roster to rearrange the slots. Storing and calling a companion resets its orders and formation.

Indoors, wedge and column slots shrink to 45% of their outdoor offsets, up to 2.5 metres. Companions follow your path through doors. In the same room they check for a visible floor and space around doorways, try a rotated slot if blocked, then fall back to your path.

## Save different crews

New saves include each member's [preferred role, ability priority and crowd control setting](PARTY-MANAGEMENT.md#choose-a-specialization). The five slots keep their original keys. New entries use version 2 and the reader still accepts version 1.

1. Call a team and set each member's Behavior. Use `/companion party save Hunt`.
2. Use `/companion store all`, wait for the party to return to the datapad, and call another team. Use `/companion party save Survey`.
3. Use `/companion party list` for all parties or `/companion party list Hunt` for one.
4. Store the current team before switching if you want only the saved members out. Use `/companion party recall Hunt`. Recall can also add missing members to a group.
5. Reuse a name to update that party. `/companion party delete Survey` removes only that preset.

Each player character has five slots. Names are case insensitive and take 1–24 letters, digits, underscores or hyphens. With a single party, `/companion party recall` still works. With multiple parties, specify which one. The first slot reads the existing `party_v1` save. Slots two through five use `party_v1_2` through `party_v1_5` with the same [member and behavior format](NAMED-PARTY-V1.md). An unreadable slot stays occupied.

## Set when a medic heals

In **Behavior**, select **Heal at** to cycle through 80%, 65%, 50% and 90%. The medic checks the lower of health and action, prioritizing the most injured patient. Higher settings start treatment sooner and can use more medicine. The default is 80%. The threshold stays with the medic across all parties. Each saved party still controls whether healing is enabled. Cures and revival keep their separate checks for skills, supplies and cooldowns.

## Repeat the checks

Run the scenarios in DevKit on a disposable sandbox with a fresh tester. They summon two alts, start fights, and overwrite and delete named test presets. Keep them off live. Run the range check after either of the other scenarios so the brawler already exists. The headless client sends commands directly. A graphical client needs the existing custom command support.

```powershell
$env:SWG_ACTOR = 'codex'
.\swg.cmd test run companion/presets companion/orders-range companion/orders --as codex --sandbox codex-orders76 --client-root /home/nate/claude-swg040/v3
```

The example uses the private test client with separate event logging (SWG-023). Substitute the name of your running sandbox with this server build. The ordinary client may interleave log text with test results. The private client logs missing Lua template lookups, so use the explicit server replies, reported distances and named combat events for these checks.

## Private verification, December 15

The test build used the existing Codex release tree with the changed companion manager, support task, AI and command code compiled in isolation. Server binary SHA-256 starts with `90020df8d813`. Sandbox `codex-orders76` ran on slot 3.

| Scenario | Result | Observed |
|---|---|---|
| `companion/presets` | 38/38 | Cycled all healing settings. Filled five slots, refused a sixth and updated a name. Ambiguous recall was refused. Hunt called the brawler alone. All entries cleared. |
| `companion/orders-range` | 9/9 | Hold reported 148 m before and after rejecting an unreachable focus. Regroup restored follow at 0 m. |
| `companion/orders` | 40/40 | 38 matching expectations and two proximity checks. Both held at 48 m, returned within 12 m, focused, stopped for five seconds during retreat and refocused. Verified dead target release, formation changes and a clean summon. |

The isolated run checked order state, distances and combat. It did not visually inspect formation spacing, measure the exact moment of healing at every threshold, or verify the additional party slots across a server restart. Check those before live release.
