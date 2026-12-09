# In-game guide (GOALS.md goal 20): first spec

Status: **phase 1 live since 2026-12-08 21:30** (Claude; owner said "Galactic Guide", then "Yes, deploy it"). The owner's choices are in section 6. What was built is in section 7.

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

## 6. Owner's choices (2026-12-08)

1. NPC in the starports first; the holobook item later.
2. The starting cities' starports (all nine).
3. Starter steps and rewards later, none now (they wait for the economy rules, goals 11 and 16).
4. A short in-character greeting, then plain pages.

Still open: the AGENTS.md line from section 5, and the `swg guide check` tool.

## 7. Phase 1 as built (2026-12-08)

- Files, all in `MMOCoreORB/bin/scripts/custom_scripts/`:
  - `guide/pages.lua`: 12 pages (welcome, companions, Jawa market, buffers, Living World, starships and
    atmospheric flight, vehicles, businesses, Resource Depot, banking, `/stat`, holidays and events), each with
    its sources. No gambling page (no terminals in the world) and no solo-rules page (waits for the baseline).
  - `guide/guide.lua`: screenplay `GalacticGuide`, the spawns and the windows.
  - `guide/guide_conv.lua` and `guide_conv_handler.lua`: the conversation.
  - `mobile/galactic_guide.lua`: a silver protocol droid named "Galactic Guide", invulnerable.
  - Included from `screenplays/screenplays.lua`, `mobile/serverobjects.lua` and `scripts/mobile/conversations.lua`.
- Spawns: Mos Eisley, Mos Espa, Bestine, Coronet, Tyrena, Theed, Moenia, Dearic and Narmle starport halls. Each
  stands beside the stock shipwright or chassis dealer. In Coronet and Dearic the shipwright's cell is behind a
  wall, so the guide uses the main hall's cell there.
- Windows: the topic list and each page are list windows. A page's text is the prompt. Its rows are "<< Back to
  the topics" and, where the page has places, "Add a waypoint: ...". The nearest place on your planet is used,
  otherwise the first one. A place can be a world x, y or a cell, and a cell resolves to its building. The buffers
  page builds its list from `DancerBufferSpawns`.
- Changing a page needs a server restart, but no rebuild.
- Test `DevKit/scenarios/guide/pages.json` **passed** 17/17 on sandbox `guide` (backup
  `20261208-211706-before-guide`, live binary), 2026-12-08 21:24:
  - conversation, topic list, Companions page, Back, Jawa market page and waypoint;
  - cell-based waypoint (Mos Eisley cantina), nearest cantina buffers waypoint, Holidays page;
  - each of the other eight guides found and talking (in range and in line of sight).
  The first run found the Coronet and Dearic guides out of sight (the shipwright cell); fixed, and the rerun passed.
- Live 2026-12-08 21:30 (backup `20261208-212830-before-guide-deploy`). Only the guide files and their three
  include lines were copied to `/opt/swgemu-solo/source/MMOCoreORB/bin/scripts`, not a full sync. Then the server
  was restarted. On live as claude: `guide/pages` 17/17 and `smoke` 2/2 passed.
- Not yet: the owner's look in the real client (page text size, the droid's spot in each hall).
