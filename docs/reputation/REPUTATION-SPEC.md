# Reputation (GOALS.md goal 21): design spec

Status: **proposal, not approved** (Claude, 2026-12-09). Nothing here is built. Every rule, number and name is a
suggestion for the owner to accept, change or drop. Section 1 is what the code does today, read from the source
(nothing was changed). Paths are under `SWGEmu-Solo/MMOCoreORB/` unless they start with `docs/` or `DevKit/`.

Goal 21: build reputation once, as its own system, early. Hutts, Black Sun, each NPC city, Imperial, Rebel and the
guilds. Landmarks (goal 5), the Smugglers' Guild, bounties, contracts, Hutt bank accounts (goal 22), law and order
(goal 23) and the moving GCW (goal 4) all read from it.

---

## 1. What exists today

### 1.1 Storage

| What | Where | Notes |
|---|---|---|
| `FactionStandingList` | `src/server/zone/objects/player/variables/FactionStandingList.h` | A field on `PlayerObject` (`PlayerObject.idl:152`), so it is saved with the character like any other field (every save, and on clean stop). |
| Imperial and Rebel | two `int` fields, `imperialPoints` and `rebelPoints` | Treated as "PvP factions". |
| Every other faction | `SynchronizedVectorMap<String, float> factions` | **Any string key works.** `increaseFactionStanding("anything", n)` just adds the key; there is no check against the faction list. |
| Hutt points | commented out (`//int huttPoints; //Disabled`) | The client packet sends 0. |
| Faction rank | `factionRank` string, plus the creature's rank number | Ranks come from `datatables/faction/rank.iff`. |

So new reputations need **no new storage and no database change**: they are new keys in the existing map.

### 1.2 Caps and ranges

From `PlayerObjectImplementation.cpp:2166-2331`:

| Faction kind | Lowest | Highest |
|---|---|---|
| Any non-GCW key (hutt, jabba, corsec...) | -5000 | 5000 |
| Imperial / Rebel, you are that faction | -5000 | rank cap = `max(1000, rankCost x 20)` (`FactionManager::getFactionPointsCap`) |
| Imperial / Rebel, you are not | -5000 | 1000 |

Quirks found:
- `setFactionStanding` has no upper cap for non-GCW keys (only `increase` caps at 5000). The GM command
  `/setFactionStanding` goes through increase/decrease, so it is capped.
- `/setFactionStanding` only accepts keys that exist in the faction list (`FactionManager::isFaction`). Lua
  `increaseFactionStanding` accepts anything.
- Every change sends the stock chat line "You gain N faction standing with `@faction/faction_names:<key>`". A key
  without a client string shows as raw text.
- Imperial and Rebel points are also **a currency**: recruiters take them for items, rank-ups and pets
  (`screenplays/gcw/recruiters/recruiterScreenplay.lua`, `minimumFactionStanding = 200`).

### 1.3 The faction list (`faction_*` Lua)

- `bin/scripts/managers/faction_manager.lua`: 71 factions as `{ key, playerAllowed, enemies, allies, adjustFactor }`.
- `FactionManager::loadData()` also loads **`scripts/custom_scripts/managers/faction_manager.lua`**, which does not
  exist yet. Entries there replace stock entries with the same key (`FactionMap::addFaction` drops then puts). This
  is a ready-made hook for our own factions, with no C++ change.
- Relevant stock keys: `imperial`, `rebel`, `hutt` (enemies: naboo_security_force, narmle, nym, corsec, imperial;
  allies: jabba, borvo), `jabba` (enemies: borvo, valarian; ally: hutt), `valarian`, `borvo`, `corsec`,
  `naboo_security_force`, `naboo`, `narmle`, `restuss`, `townsperson`, `thug`, `bandit`, `pirate`.
- **Missing:** Black Sun (ground Black Sun mobiles on Rori and in Death Watch have `faction = ""`; space ships use
  `blacksun`, which is not in the list), any per-city faction other than the security forces, and any guild.

### 1.4 Where standing changes today

| Source | Code | Effect |
|---|---|---|
| Killing a faction NPC | `CreatureManagerImplementation.cpp:662-671` -> `FactionManager::awardFactionStanding` | Gain `level x adjustFactor` with each enemy of the dead NPC's faction; lose **2x** that with its faction and its allies. Imperial/Rebel only change on GCW kills. Event mobs give nothing. In a group, only the top-damage player gets it. No daily limit. |
| Space kills | `FactionManager::awardSpaceFactionPoints` | Overt pilots only, Imperial/Rebel rewards. |
| PvP kills | `awardPvpFactionPoints` | +30 own side, -45 other side. |
| GCW faction missions | `MissionObjectiveImplementation.cpp:125-160` | Imperial/Rebel only. Other mission types give no standing. |
| Theme parks | `themeParkLogic.lua:1898` `rewardType = "faction"` | 181 rewards: Jabba (+25 to +200, key `jabba`), Imperial, Rebel, Nightsister, and others. |
| Quest conversations | Death Watch, Warren, Corvette, CoA, space squadrons, Syren, darn droid | Small fixed gains. |
| Recruiter | `FactionRecruiterContainerComponent.cpp:118`, `recruiterScreenplay.lua` | +500 for joining; points spent on items. |
| Law | `ReactionManagerImplementation.cpp:343` (emote fines), `ContrabandScanSessionImplementation.cpp:405,755,789` | Lose Imperial (or the scanner's faction) standing. |
| GM | `/setFactionStanding <player> <key> <value>`; `SuiManager.cpp:430` (+100000 Imperial/Rebel) | |

### 1.5 Where standing is read today

| Reader | Rule |
|---|---|
| NPC aggression (`AiAgentImplementation.cpp:4405`) | Standing **<= -3000**: that faction's NPCs attack you. **>= 3000**: they never do. |
| Social reactions (`ReactionManagerImplementation.cpp:216`) | >= 3000 nice, <= -3000 mean, otherwise neutral. |
| Faction turrets (`InstallationObjectImplementation.cpp:817-828`) | Attack you at <= -3000, or at >= 3000 with one of their enemies. |
| Recruiters, Corvette ticket givers, space squadrons, CoA | Fixed thresholds (e.g. `< 0`, `>= 200`). |
| Theme park `permissionType = "faction"` | Checks your GCW side only, not standing. The Jabba theme park is not gated by standing. |
| `/snoop <player> faction` (`SnoopCommand.h:366`) | Shows Imperial and Rebel only. |
| Client: character sheet, Faction tab | `FactionRequestMessageCallback` -> `FactionResponseMessage` sends **every key** with its value. Names come from the client file `string/en/faction/faction_names.stf`. |

### 1.6 Decay

None. Nothing lowers standing over time, online or offline.

### 1.7 Reference Library

Little prior art. The index (`swg ref search`) has player questions about Jabba and Gungan standing, and one MTG dev
note that the faction formula is `level x adjustFactor`. MTG adds six mob factions to `faction_manager.lua`
(blackscale, hoverdale, krayt_cult, laserflit, sand_pirate, sand_splitter; `Reference Library/digests/mtg-vs-solo.md`).
No server in the library has a reputation system beyond stock standing. Treat this as our own design.

---

## 2. Factions (proposal)

Reuse stock keys where they exist, so old content (Jabba theme park, kills) keeps counting. New keys go in
`custom_scripts/managers/faction_manager.lua`.

| Group | Key | Name shown | New? | Notes |
|---|---|---|---|---|
| GCW | `imperial` | Galactic Empire | stock | See 3.3: points stay a currency. |
| GCW | `rebel` | Rebel Alliance | stock | |
| Underworld | `hutt` | Hutt Cartels | stock | The main underworld reputation. Landmarks in Hutt space, Hutt loans and accounts. |
| Underworld | `jabba` | Jabba's Court | stock | Kept for the theme park. Proposal: Jabba gains also give half to `hutt`. |
| Underworld | `black_sun` | Black Sun | **new** | Rival of the Hutts. Separate from the space key `blacksun` so space rewards don't change. |
| City | `city_mos_eisley`, `city_mos_espa`, `city_bestine`, `city_coronet`, `city_tyrena`, `city_theed`, `city_moenia`, `city_dearic`, `city_narmle` | the city's name | **new** | The nine starting cities (same list as the Galactic Guide). More cities later, as data. |
| Guild | `guild_smugglers` | Smugglers' Guild | **new** | Contraband runs, Hutt/Black Sun jobs. |
| Guild | `guild_bounty_hunters` | Bounty Hunters' Guild | **new** | Bounty missions, warrants. |
| Guild | `guild_hunters` | Hunters' Guild | **new** | Creature hunts, trophies. |
| Guild | `guild_mercenaries` | Mercenary Guild | **new** | Contracts, escorts, defence. |

That is 18 reputations: 4 stock and 14 new. Stock security forces (`corsec`, `naboo_security_force`) stay as they are;
a city can name one as its "law" (section 5).

Each reputation is a data row in `custom_scripts/reputation/rep_factions.lua`: key, name, group, home planet,
rivals and their spill rates, the tier names it uses, and its unlocks. Adding a city or guild is a data edit and a
restart.

---

## 3. Scale and tiers (proposal)

### 3.1 Scale

Keep the stock range, **-5000 to +5000**, so stock NPC behaviour at +/-3000 lines up with our tiers.

| Tier | Range | What it means | Stock behaviour already at this level |
|---|---|---|---|
| Hated | -5000 to -3000 | Kill on sight | That faction's NPCs and turrets attack you; mean reactions |
| Hostile | -2999 to -1000 | Refused service, bounties possible | |
| Unfriendly | -999 to -250 | Higher prices, cold greetings | |
| Neutral | -249 to 249 | Default | |
| Friendly | 250 to 999 | Small discounts, basic jobs | |
| Trusted | 1000 to 2999 | Better jobs, vendor stock, guild membership | |
| Honored | 3000 to 4499 | Landmark buy-in, top contracts | That faction's NPCs never attack you; nice reactions |
| Revered | 4500 to 5000 | Titles, unique perks | |

### 3.2 Pace

- Friendly in an evening, Trusted in a week of normal play, Honored as a long-term goal (weeks), Revered rare.
- Kills alone should not get you past Trusted. Proposal: kill gains stop counting above 1000 for **our** factions
  (stock factions keep stock rules, goal 13); Honored and Revered need missions, contracts, events or businesses.
- Soft daily limit (proposal): after 500 points gained with one faction in a day, further gains that day are
  halved. Losses are never limited. "Day" = server-running day, not calendar day (offline policy, section 6).

### 3.3 Imperial and Rebel

Their points are spent at recruiters, so a tier made from points would drop every time you buy something.
Proposal: the GCW tier is **read from your faction rank** (and standing only while you are not a member). Stock
points, caps, recruiters and rank-ups are unchanged. Open decision Q3.

---

## 4. Earning and losing (proposal)

Every change goes through one Lua helper, `Reputation:change(pPlayer, key, amount, source)`. It applies the daily
limit, applies rival spill (section 5), calls the stock `increase/decreaseFactionStanding`, and writes the log
(section 8). Stock C++ paths (kills, theme parks) keep calling the stock functions directly; they are not logged in
v1.

| Source | Gain | Loss | When |
|---|---|---|---|
| Kills | Stock rule for stock factions. New factions get kill rules only once mobiles carry the key (e.g. set Rori Black Sun mobiles to `black_sun`). | Killing a faction's members: stock 2x rule. | v2 (changing mobile factions changes aggression) |
| Theme parks and quests | Stock rewards. Proposal: Jabba rewards also give 50% to `hutt`. | | v1 option |
| World events | New `reputation = { key = amount }` block in event files, paid with the other rewards by `world_event_runner.lua`. A Tusken raid on Mos Eisley: +100 `city_mos_eisley`. | Failing to defend: small city loss. | **v1** |
| Terminal missions | A mission taken at a city's terminal gives a little city reputation (e.g. +10 x difficulty band). Bounty missions also give `guild_bounty_hunters`. | Abandoning: a small loss. | v2 (small C++ hook in mission completion) |
| Businesses | Tier-ups and milestones give reputation with the HQ's nearest NPC city; faction contracts give the buyer's faction and cost its rival. Landmark ownership gives a steady +rep cap raise (Revered reachable). | A business in debt loses city reputation. | v2+ (goal 5) |
| Bounties | Bounty Hunters' Guild for completed bounties; Hutt warrants give `hutt`. | Killing a Hutt-protected target costs `hutt`. | v2 |
| Smuggling | Contraband runs give `guild_smugglers` plus `hutt` or `black_sun` (whoever gave the job). | Caught at a scan: stock Imperial loss, plus a city loss where caught. | later (goal 23 law and order) |
| Donations and bribes | Pay credits at a faction contact for reputation (a sink). Capped per week; never past Trusted. | | v2 (credit sink, goal 16) |
| Betrayal | Working for a faction's rival (section 5). | Spill loss. | v1 (via the helper) |

---

## 5. Rivals and allies (proposal)

Stock kill rules already use `enemies`/`allies` in the faction list. For non-kill gains we add **spill**: a gain
with one faction changes others by a fixed share.

| Gain with | Also changes | Share |
|---|---|---|
| `hutt` | `black_sun` | -50% |
| `black_sun` | `hutt` | -50% |
| `jabba` | `hutt` | +50% (proposal) |
| `imperial` | `rebel` | stock rules only (no extra spill) |
| `guild_smugglers` | `imperial` | -25% (only for smuggling jobs, not for every guild gain) |
| `guild_bounty_hunters` | `hutt` or `black_sun` | depends on the target, per job |
| `city_*` | `hutt` | 0 by default; Mos Eisley and Mos Espa: +10% (Hutt towns). Imperial-held cities could give +10% `imperial` once the GCW moves (goal 4). |
| City "law" | Each city names a law faction (`corsec` for Coronet and Tyrena, `naboo_security_force` for Theed and Moenia). Hated with the law key makes that city Unfriendly at best. | |

Spill never triggers more spill (one step only).

---

## 6. Decay (proposal)

**No decay in v1.** Reasons: the offline-time draft (`docs/offline-time/OFFLINE-TIME-POLICY.md`) says a stopped
server should never cost you anything, and stock standing has never decayed. Decay would punish a solo player for
playing other content.

If decay is wanted later, the rule would be:
- Only Honored and above, only toward 3000 (never below a tier floor that makes NPCs hostile).
- Counted in **server-running days**, never server-stopped time, using the downtime helper from offline rule 11.
- A separate **heat** value (wanted level, goal 23) is the place for fast decay, not reputation.

---

## 7. What tiers unlock (proposal)

Unlocks are rows in `rep_factions.lua`, checked with `Reputation:atLeast(pPlayer, key, "Trusted")`.

| Tier | Vendors and prices | Landmarks and businesses | Guilds and jobs | NPC attitude |
|---|---|---|---|---|
| Hated | Refused | Can't own a business in that city | Bounties posted on you (later) | Stock: attack on sight |
| Hostile | Refused | | | Rude greetings; guards watch you |
| Unfriendly | +10% | | | Cold greetings |
| Neutral | list price | | Basic jobs | Normal |
| Friendly | -5% | | Guild contact talks to you | Warm greetings |
| Trusted | -10%, extra stock | Found a guild business (e.g. Smugglers' Guild needs `hutt` Trusted, BUSINESS-TYPES.md) | Guild member: better contracts | Residents greet you by name |
| Honored | -15% | **Landmark buy-in** (BUSINESS-PROGRESSION.md section 2, step 2) | Top contracts; Hutt account and Hutt loans (goal 22) | Stock: never attacked |
| Revered | -20%, unique item | Landmark perk bonus | Title, decor reward (goal 23 renown) | Special greeting, small free favours |

Price changes apply only to our own vendors and contacts, never to stock trainers or the bazaar (goal 13).
Discounts are capped together with business bonuses (BUSINESS-PROGRESSION.md stacking cap).

---

## 8. How players see it (proposal)

1. **Character sheet, Faction tab (stock, free).** It already lists every key with its number. New keys need names
   in `string/en/faction/faction_names.stf`: ship a copy of the client's file with our rows added, in a DevKit mod
   like `DevKit/mods/solo_economy`. Until the owner installs it, new keys show as raw text there and in the chat
   lines. The tab shows numbers, not tiers.
2. **Reputation window (SUI, new).** A list: `Hutt Cartels: Trusted (1,820 / 3,000)`, grouped by Underworld, Cities,
   Guilds, GCW. Pick a row: tier, points to next tier, what this tier gives, what the next one gives, rivals, and
   the last five changes with their reason. Opened from:
   - a new **Reputation** page on the Galactic Guide droid (no client change, works on day one);
   - later `/reputation`, a command row in `DevKit/mods/solo_commands` (owner installs, like `/companion`).
3. **Chat lines.** Stock "You gain N faction standing with X" stays. When a tier changes, add one line:
   "Your reputation with the Hutt Cartels is now Trusted."

---

## 9. GM and DevKit controls (goal 15) (proposal)

In game, said in spatial chat like the `lw` commands, GMs only:

| Command | Does |
|---|---|
| `rep show [player]` | All reputations, value and tier |
| `rep set <player> <key> <value>` | Set a value (also works through stock `/setFactionStanding` once keys are in the list) |
| `rep add <player> <key> <amount> [reason]` | Change through the helper, with spill and log |
| `rep why <player> <key>` | The last 50 changes: time, amount, source, spill |
| `rep reload` | Re-read `rep_factions.lua` |
| `rep pause` / `rep resume` | Stop all new gains and losses (stock kills still apply) without touching saved values |

- **Log:** per character, last 50 changes in persistent player screenplay data (`writeScreenPlayData`, the same
  way businesses store `SoloBusiness/owned`). Also a server log line per change for `swg server log`.
- `/snoop <player> faction` today shows only Imperial and Rebel. `rep show` covers the rest; no C++ change in v1.
- DevKit: a test `DevKit/scenarios/reputation/basic.json`; later a Dev Hub panel that reads `rep show` output.
- Goal 16: donations and bribes write a `TransactionLog` entry like businesses do.

---

## 10. Companions and Living World (proposal)

**Companions** are your own alt characters, so each already has its own standing list.
- Kills: stock code gives kill standing only to the top-damage *player* when grouped. A summoned companion is not a
  player, so you get it (to check in a test).
- Unlock checks use the character doing the action. A companion's timed task (goal 2) can earn reputation for the
  companion alt, not for you.
- Later (goal 23 account legacy, owner decides Q8): unlock checks could use the best value across your account for
  cities and guilds, never for GCW or underworld (those are personal choices).

**Living World residents** have no standing of their own (they are `townsperson` NPCs and are not saved).
- They **read** yours: a resident in Mos Eisley greets you by tier with `city_mos_eisley` (and Hutt tier for Hutt
  contacts). One extra greeting line per tier band in the chat corpus.
- Resident "memory of you" (LAYER-1-SPEC section 7.4) is separate and stays as is.
- Later: residents who are faction members (an Imperial officer, a Hutt thug) use the stock +/-3000 reactions.
- Player bots (paused) would get their own standing for free if they become real characters.

---

## 11. v1 slice (about 1-2 days)

Reuses `FactionStandingList` and the stock increase/decrease functions. Lua and data only; **no C++ change, no
database change.** One optional client mod (strings).

1. **Factions:** create `bin/scripts/custom_scripts/managers/faction_manager.lua` (already loaded by
   `FactionManager::loadData`) with the 14 new keys, `playerAllowed = true`, rivals as enemies. No mobile uses them
   yet, so NPC behaviour doesn't change. `/setFactionStanding` then accepts them.
2. **Data:** `custom_scripts/reputation/rep_factions.lua` (factions, names, groups, tiers, spill) and
   `rep_config.lua` (daily limit, kill ceiling, on/off).
3. **Helper:** `custom_scripts/reputation/reputation.lua`: `get`, `tier`, `atLeast`, `change` (limit, spill,
   stock call, tier-change line, log).
4. **Window:** the SUI list and detail view, opened from a new Galactic Guide page.
5. **GM:** `rep show / set / add / why`.
6. **First earning hooks:** world event `reputation` rewards (the Mos Eisley Tusken raid gives `city_mos_eisley`),
   and Jabba theme park rewards spilling 50% to `hutt`.
7. **First unlock (pick one, Q6):** for example the Galactic Guide greets you by Mos Eisley tier, or one solo vendor
   gives the city discount.
8. **Strings (optional):** `faction_names.stf` with the new rows in a DevKit mod; owner installs.
9. **Test:** `DevKit/scenarios/reputation/basic.json`: `rep set` a tester to 990 Mos Eisley, run a tiny event or
   `rep add`, expect "now Trusted"-style line, expect `rep why` to show it, expect a Hutt gain to lower Black Sun by
   half, expect the daily limit to halve gains, expect values to survive a relog.

Not in v1: kill rules for new factions, mission and bounty hooks, smuggling, donations, landmarks, decay, account
legacy, `/reputation` command.

---

## 12. Open decisions for the owner

1. Factions: is the list in section 2 right (Hutt Cartels, Jabba kept separate, Black Sun, 9 starting cities, 4
   guilds)? Yes / change.
2. Tiers: eight tiers on the stock -5000..5000 scale, lined up with the stock +/-3000 behaviour? Yes / change.
3. Imperial and Rebel tier: from faction rank (points stay a currency), or from points like everyone else? Rank /
   points.
4. Kills: stop counting kill gains above 1000 for our new factions? Yes / no.
5. Daily soft limit (gains halved after 500 a day per faction)? Yes / no / other number.
6. First v1 unlock: Guide greeting by tier, or a 5% city discount at one solo vendor? Greeting / discount.
7. Decay: none (recommended), or slow decay of Honored and above during server-running days only? None / slow.
8. Companions: unlocks per character only (recommended), or best-of-account for cities and guilds later? Per
   character / account.
9. Hutt vs Black Sun spill at -50%: right, softer (-25%), or none? -50 / -25 / none.
10. Strings mod: ship `faction_names.stf` in v1 (you install the TRE), or wait and live with raw names? v1 / later.
11. Donations and bribes as a credit sink, capped at Trusted? Yes / no.
12. Later: set Rori and Death Watch Black Sun mobiles to `black_sun` so killing them counts (also makes them hostile
    to you at Hated and friendly at Honored)? Yes / no.
