# Living World: player bots (spec)

Status: draft, 2026-12-07. Owner's direction, given after walking through layer 1: residents
"look like normal NPCs". The owner wants bots that **play like players**: hunting, crafting,
gathering, grouping, and buying and selling.

Layer 1 (`LAYER-1-SPEC.md`) stays in place. Its NPC residents fill the cantina and starport as
background. Player bots are a separate system that reuses the roster idea, the schedules and the
chat corpus.

## 1. The idea in one paragraph

A player bot is a **real character on a real account**, logged in by Core3's own headless client
(`core3client`, the one the DevKit tests already use) and driven by a small brain program.

To the server it is a player like any other:
- its species, hair and customization come from character creation;
- it has real skills, XP, inventory, credits and a bank;
- it appears in `/who`, can be grouped and can trade;
- it shows up as a player in examine, radial menus and the client's player list.

Nothing on the server has to fake any of that. The work goes into the client (it must be able to do
what a player does) and into the brain (it has to want to do it in a believable way).

## 2. Parts

| part | where | job |
|---|---|---|
| `core3client` play action | `src/client/actions/PlayAction.cpp` | the bot's hands: moves, commands, targets, radials, SUI, and later crafting and bazaar packets. It already reads one step at a time from a file (stdin mode), so a brain can drive it live. |
| bot brain | `DevKit/swgkit/bots/` (Python 3, runs **inside WSL** next to the server) | one loop per bot: reads the events the client reports, decides the next step, writes it. Python runs in WSL so the pipe goes straight to the client, with no `wsl.exe` hop per bot. |
| bot daemon `swg-botd` | WSL, started and stopped with the server | reads the bot roster and schedule; logs bots in and out at their hours; restarts a crashed bot; caps how many run at once. |
| roster | `living_world/bots.lua` (shared shape with the resident roster) | name, account, species/look, profession plan, home city, schedule, temperament (chatty, grinder, social). |
| DevKit | `swg bots list/start/stop/status/log/make`, a **Bots** card on the Living World tab | owner controls; logs; "where is everyone". |

Bot accounts are normal accounts with **admin level 0**, so they carry no GM tag and can't use GM
commands. One-time setup a bot can't do itself (a new character's starting skills, a catch-up skill
grant) goes through a server-side Lua hook keyed on the bot roster. It never goes through the bot
holding GM rights.

## 3. What the client can do today, and what it is missing

Can do: log in and create a character (with hair and customization), zone in, slash commands,
spatial chat, target the nearest object by name, walk **outdoors** in short hops, radial menu picks,
answer SUI lists, inventory tidy, ship flight and fire.

Missing, roughly in the order bots need them:

1. **Combat loop**: auto-attack until the target dies; notice "I'm being attacked"; read own HAM
   and wounds from the creature deltas (needed to decide when to rest or run).
2. **Looting**: open a corpse (radial "loot"), take everything, notice "inventory full".
3. **Indoor movement**: `DataTransformWithParent` (cell-local) so bots can walk into the cantina,
   the bank and the starport instead of spawning there.
4. **Selling**: junk dealer conversation (`conversation` packets: start, pick option, stop).
5. **Travel**: buy a ticket at a terminal (SUI), use the ticket at the shuttle, ride, arrive.
6. **Grouping**: `/invite`, `/join`, `/disband` are plain commands; the client must read the group
   invite and group membership deltas.
7. **Gathering**: survey tool use (SUI resource list), `/sample`, read resource deltas.
8. **Crafting**: the crafting session packets (select schematic, add ingredients, assemble,
   experiment, create). This is the biggest client job.
9. **Bazaar**: auction query, bid/buy, create sale (`AuctionQueryHeadersMessage`,
   `CreateImmediateAuctionMessage`, `BidAuctionMessage`, retrieve).

Each one lands with a DevKit scenario that proves it against the live server, like every client step
so far.

## 4. Behaviour (the brain)

A bot's session is a **plan for today** made at login from its profession, level, temperament and
the hour. Example for a level 22 marksman/scout, "grinder":

> log in at Mos Eisley starport, stop at the cantina (5–15 min, says hi to people it knows), walk
> out the east gate, hunt for 40–90 min within its level band, loot, rest when HAM is low, go back to
> town when inventory is full or the session is half over, sell junk, cantina again, log out.

Rules that make it read as a player and not a bot:
- **Imperfect.** It pauses, goes AFK for a few minutes, sometimes takes the long way, doesn't always
  loot, occasionally dies and goes back to the cloning centre complaining.
- **Talks like layer 1 residents** (same corpus and memory of you), plus activity talk: "anyone
  want to group for tuskens?", "selling bone fragments cheap", "lol died to a rill".
- **Levels for real.** XP comes from what it actually does. Skill boxes are bought from the real
  trainers when it has the XP. A catch-up grant exists only so a new bot does not start at 0 on a
  server that has been running a while.
- **Never in the player's way.** It doesn't steal your kills (it leaves a target that is already
  tapped), doesn't follow you, and doesn't spam chat. Every bot can be stopped from the DevKit.

## 5. Milestones and acceptance

**M1: one hunter, outdoors.** One bot logs in at its scheduled hour, walks from the edge of Mos
Eisley into the desert, picks creatures in its level band, fights them with its own weapon, loots,
rests when hurt, keeps going for its session, walks back and logs out. Accept:
- a 2-hour run with no stuck bot;
- real XP gained (checked in the database);
- a measured cost per bot (CPU and memory of the client and the brain).

**M2: town life.** Indoor movement, walking into the cantina and starport, chat from the corpus,
selling loot to a junk dealer, banking. Several bots on different schedules.

**M3: grouping.** Bots group with each other for hunts. They answer your `/invite` (sometimes no:
"busy, sorry") and they ask you.

**M4: gathering.** Survey, sample; later place and empty harvesters.

**M5: crafting.** A crafter bot crafts what its trade makes from what it gathered or bought.

**M6: bazaar.** Crafters and hunters list items; bots buy what they need. Prices follow supply.

**M7: travel.** Shuttles between cities and planets; bots have home cities but visit.

## 6. Cost and limits

- One `core3client` process per bot; it is small (no rendering), but each one is a full connection
  the server works for (objects in range, combat, chat). M1 measures the real cost before we plan the
  size of the population. Target: 10–20 bots on this PC without a noticeable hit to your own play.
- Bots only exist while the server runs, and the daemon logs them out cleanly on stop (link-dead
  characters stay in the world for 3 minutes otherwise).

## 7. Open questions for the owner

1. How many bots at once, at most? (A guess until M1 measures cost.)
2. Should bots be in `/who` and in the galaxy's player count? (They will be, unless we hide them.)
3. Can bots die and lose items like you do, or should they be spared the item decay?
4. Should one roster name serve both a layer 1 NPC resident and a player bot (same person, two
   ways of showing up), or keep them apart?
