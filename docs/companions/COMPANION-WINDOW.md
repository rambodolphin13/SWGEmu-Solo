# Companions step 3: the companion window

Goal 2, step 3. Design doc for companions as a whole: https://claude.ai/artifact/MAbzfmqFgSSo35NXevm1RT
("Control panel" section). Claude, 2026-12-06.

**Status (2026-12-06): the window is live, opened from the radial (option 3, first half).** Every companion device's
radial menu has an **All companions** row (radial id 74, `SERVER_MENU7`) that opens the roster; picking a row opens that
companion's window. Test: `DevKit/scenarios/companion/window.json`, 10/10 as kit and as claude.

**`/companion` is live on the server (same day); the client needs the TRE to send it.** `CompanionCommand.h`,
registered in code (`registerSpecialCommands`), so the server does not need any TRE. The client row is in
`DevKit/mods/solo_commands/solo_commands.tre` (a copy of `command_table_ground.iff` with a `companion` row; see that
mod's README for rebuilding and installing). Installing it into the client is the owner's step. Test:
`DevKit/scenarios/companion/command.json`, 12/12 as kit. Owner choices: option 3; the roster shows only the alts
(question 3 left at the default); quick commands as listed below, except `call` without a name only works when you
have a single companion (there is no "last called" memory).

Closing Behavior, Gear, Abilities or the task windows (or sending a task) now brings the companion window back when
they were opened from it; opened from the datapad radial, they close as before.

What was built differs from the draft below in small ways:
- Roster rows read `Name (Professions): status`, and the header says how many are out (there is no "out of N" limit
  yet: that comes with several companions out at once, step 4).
- Status words: Out with you (health %, fight setting) · In the datapad · Away (task, back in) · Back from (report
  waiting) · Recovering after a fall · With you in space.
- The companion window lists `<< All companions` first, then the rows for its state, then Behavior, Gear and
  inventory (not while away), Abilities and Refresh. After Call or Store the window opens again with the new state
  (2 s later).

## Why

Everything a companion can do already works, but it is spread over each companion's datapad device: one radial
menu per alt, with Call/Store, Send on a task, Task status, Behavior, Gear and inventory, and Abilities. With
several alts you have to open the datapad, find the right device and remember what state each one is in. The window
puts every companion and every action in one place, and shows at a glance who is out, who is away on a task and when
they come back.

Nothing about how companions behave changes. The window calls the same code the radial menus call today
(`AccountCompanionManager::showBehavior`, `showGear`, `showAbilities`, `sendTaskKindMenu`, `showTaskStatus`, and the
device's call/store), so there is one source of truth and the radial menus keep working.

## What the player sees

### 1. Roster (all companions)

Opened with `/companion` (see "How it opens" below). A list window, one row per other character on the account:

```
Companions                                    (1 of 1 out)
  Wemi      Medic, Rifleman        Out with you: 82% health, Aggressive
  Skeha     Brawler, Scout         Away hunting on Naboo, back in 1 h 20 m
  Doran     Artisan, Surveyor      In the datapad
  Tavo      Pilot (Rebel)          Can't be called for 3:40 (was killed)
```

- Status words: Out with you · In the datapad · Away (task, planet, time left) · Task finished (report waiting) ·
  Resting after death (time left) · Wingman / Gunner (in space).
- Professions are the character's highest skill boxes (e.g. "Medic, Rifleman"), the same text the Abilities window
  already builds.
- Buttons: **Open** (the picked companion's window), **Refresh**, **Close**.
- Header shows how many are out against the limit (`Core3.AccountCompanions` max out).

### 2. One companion

A list window for the picked character. Only the actions that make sense right now are listed:

| State | Rows |
|---|---|
| In the datapad | Call · Send on a task · Last task report · Behavior · Gear and inventory · Abilities |
| Out with you | Store · Behavior · Gear and inventory · Abilities · (in space: seat or wingman status) |
| Away on a task | Task status (time left, where, what so far) · Call back early · Behavior · Abilities |
| Task finished | Collect report (ends the task, gives rewards, shows the report) · then the "In the datapad" rows |
| Resting after death | Time left · Behavior · Gear and inventory · Abilities |

Picking a row opens the existing window for it (Behavior, Gear, Abilities, task menus). When that window closes, the
companion window opens again, so you can change several things without starting over. **Back** returns to the roster.

The top line repeats the status in full sentences, e.g. "Wemi is out with you. Health 82%, action 60%, mind 90%.
Fighting: Aggressive. Looting: off."

### 3. Quick commands (optional, same command)

For a keyboard player, without opening windows:

```
/companion                     roster
/companion <name>              that companion's window
/companion call <name>         call (or "call" alone: the last one you called)
/companion store [<name>|all]  store
/companion status              one chat line per companion (the roster as text)
```

Names match the start of a first name, case-insensitive ("/companion call we").

## How it opens: a decision for the owner

The pre-CU client only sends slash commands that are listed in its own command table (`datatables/command/
command_table.iff`). Existing project commands avoid this by hanging off `/server` (admin only). Options:

1. **Add `companion` to the client's command table (recommended).** A small `.tre` with the updated datatable,
   built and checked with the DevKit (`swg tre ...`), plus a server command (`CompanionCommand.h`, `commands/
   companion.lua`). Installing the `.tre` into the client is your call, as with every TRE. Gives a real `/companion`
   and the quick commands. Needs one client restart.
2. **No client change:** a "Companions…" row on every companion device's radial menu opens the roster. Works today
   without any TRE, but needs a datapad click first, and there are no quick commands.
3. Both: the radial row now, the command once the TRE is installed.

I'd build 3: the radial row works the moment the server restarts, and `/companion` follows when you install the TRE.

## How it's built

- `AccountCompanionManager::showRoster(owner)` and `showCompanionPanel(owner, device)`: two `SuiListBox` windows,
  with new stages (`STAGE_ROSTER`, `STAGE_PANEL`) in `AccountCompanionSuiCallback`, the same pattern the Behavior and
  task windows use. Row ids carry the device object id, so a pick goes straight to that device.
- Reopen-after-close: the existing windows take an optional "return to panel" flag in their callback.
- Call/Store use the device's own call/store code (the same path as the radial), so the checks for task lockout,
  death cooldown, the out limit, space and travel stay in one place.
- Status text: `describeTask`, `getTaskEnd`, the death-cooldown time and the stand-in's pools; no new saved data.
- Option 1 adds a command class and Lua entry, and a client datatable row in a new mod under `DevKit/mods/`.

## Tests (DevKit scenarios, `companion/window*.json`)

- Roster lists both alts of a two-character test account with the right status words.
- Open a companion → Call → roster shows "Out with you"; Store → "In the datapad".
- Send on a task from the panel → roster shows "Away … back in"; Call back early ends it.
- Behavior from the panel changes a setting, and the panel reopens afterwards.
- `/companion call` and `store all` (option 1 only; the test client can send the command without the TRE, but the
  real client needs it installed).

## Not in this step

- Several companions out at once (step 4), crafting and loot changes (step 4).
- A richer layout with portraits or bars: the pre-CU client's SUI list windows are text rows only.
- Business staffing from the window (goal 5): a later row once businesses exist.

## Questions for the owner

1. How it opens: option 1, 2 or 3 (recommended 3)?
2. Is the list of quick commands right, or do you want fewer?
3. Should the roster also list characters that can't be companions (for example, the one you're playing), greyed
   out, or only the alts?
