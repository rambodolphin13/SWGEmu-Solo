# In-game guide (GOALS.md goal 20): first spec

Status: **suggested** (Claude, 2026-12-06). Nothing is built yet. The owner approves the scope before work starts;
the open choices are listed at the end.

## 1. Goal

A new character, or a friend joining, can learn every custom system on this server in game: what it is, where to
find it and the first thing to do. The text lives in one data file in the checkout, so a change to a system and a
change to its guide page land in the same commit.

## 2. What the player sees

**A "Galactic Guide" NPC in each starport hall** (Mos Eisley first, then the other starting cities). Talking to it
opens a list window:

```
Galactic Guide
  Companions                 (your other characters travel with you)
  Jawa traders and vendors
  Buffers (dancer, musician, doctor droid)
  Gambling
  Living World residents
  Events and holidays
  Starships (JTL changes)
  Server rules for solo play
  -- Close --
```

Picking a topic opens a message window with the page (a few short paragraphs, under about 1,500 characters: the
SUI message box is small) and two buttons: **Back** (the list again) and **Waypoint** (where the topic has a place,
e.g. the nearest Jawa trader; the guide adds a waypoint to the datapad).

**Later (phase 2): a holobook item** in the inventory of new characters, with the same topics in its radial menu.
The item needs a client template, so it waits until a client TRE change is installed anyway (the owner installs
TREs).

**Later (phase 3): starter steps** per topic ("talk to a Jawa trader", "call a companion"), tracked per character,
with a small reward (credits or a decor item) for finishing each. Needs owner rules on rewards (goal 16, economy).

## 3. Pages (first draft list, from what exists today)

| Topic | Source of truth in the checkout | Place for the waypoint |
|---|---|---|
| Companions | `docs/companions/` (radial window, `/companion` once the command TRE is installed) | none |
| Jawa traders and vendors | `custom_scripts/screenplays/*_vendor.lua`, `jawa_*.lua` | nearest vendor spawn |
| Buffers | `custom_scripts/screenplays/events/*buffer*`, `doctor_droid_spawns.lua` | nearest buffer |
| Gambling | GOALS.md goal 18 (bets 100-10,000, slots and roulette) | none today: no terminals are placed in the world |
| Living World | `docs/living-world/LAYER-1-SPEC.md` (cantina and starport residents, they remember you) | Mos Eisley cantina |
| Events and holidays | `custom_scripts/world_events/` | current event, if one runs |
| Starships | GOALS.md goal 1 (component repair at the starship terminal, escape pod, hyperspace fixes) | none |
| Solo rules | `docs/baseline/SOLO-CHANGES.md` (XP x7, lots 200, pets, factories, ...), once the owner marks the approved ones | none |

Each page states only what is live. A system that is planned gets no page.

## 4. How it is built

- `custom_scripts/guide/pages.lua`: a Lua table of topics (`id`, `title`, `text`, optional `waypoint` with planet,
  x, y and label). The only file a writer touches.
- `custom_scripts/guide/guide.lua`: a screenplay with a conversation template, the same pattern as the custom
  vendors (`custom_scripts/screenplays/*_vendor.lua` plus `convos/*_conv.lua` and `*_conv_handler.lua`). The
  conversation opens a `SuiListBox` of titles; a pick opens a `SuiMessageBox` with Back and Waypoint.
- Spawns: one static guide per starport hall, placed by `spawnMobile` with the cell id, checked against stock NPCs
  with the same check `swg living venues` uses.
- No C++ change, no client change for phase 1.
- Test: `DevKit/scenarios/guide/pages.json`: talk to the guide, open each topic, expect its title in the window,
  press Waypoint on one and expect the waypoint message.

## 5. Keeping the guide true

- A DevKit check (`swg guide check`, phase 1): every page names its source files; the check fails when a source
  file changed in a later commit than the page. The writer then rereads the page.
- AGENTS.md could add one line: "when you change a custom system, update its page in `custom_scripts/guide/pages.lua`".
  (Owner decision.)

## 6. Open choices for the owner

1. NPC in the starports first (phase 1, no client change), or wait and do the holobook item first?
2. Which cities get a guide NPC? (Suggested: the starting cities' starports.)
3. Starter steps with rewards (phase 3): wanted, and how big a reward?
4. Should the guide speak in character ("Welcome, traveller...") or plainly?
