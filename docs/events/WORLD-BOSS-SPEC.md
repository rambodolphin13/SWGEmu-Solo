# World Bosses (GOALS.md goal 4, on goal 8's event runner)

Status: **draft for the owner** (Claude, 2026-12-09). Nothing here is on the server or in the checkout's Lua.
Draft files: `DevKit/state/drafts/events/kimogila_brood_mother.lua` (event) and
`DevKit/state/drafts/scenarios/events/kimogila-brood-mother.json` (test).

Goal: a world boss for **one player plus their account companions**, that also works for a few friends, built on
the World Event Runner (`custom_scripts/world_events/world_event_runner.lua`) with data files, not new C++.

## 1. What the runner does today

Read from the runner (893 lines), `DevKit/swgkit/events.py` and `DevKit/README.md` "World events".

| Area | Today |
|---|---|
| File | `defs/<name>.lua`, `return { title, about, planet, x, y, radius, range, duration, galaxy, announce{start,finish,expire}, waves{...}, rewards{...} }`. Read when the event starts. A copy in `<server bin>/world_events/defs/` wins over the checkout. Unknown keys are ignored by the runner **and** by `swg event check`. |
| Spawns | Waves of `{ template, count, name, dx, dy, radius }`. `spawnMobile` with respawn 0, not saved. At most 60 a wave, 5 events at once. A custom `name` is applied after spawn. |
| Wave timing | Wave 1 after `delay` seconds; later waves `after = "cleared"` (all of the previous wave dead + delay) or `after = "time"` (delay after the previous wave spawned). |
| End | `done` when the last wave has spawned and everything is dead; `expired` when `duration` runs out (all mobiles removed); `stopped` by the kit. |
| Participants | Every **player** that was ever within `range` m of the centre (polled every 2 s). Companions are AI pets, so they are not counted. |
| Rewards | On `done` only, to each participant still online: the same `credits`, rolls on `loot = { {group, level, chance, count} }` with `createLoot` into the inventory, a `message`. Logged (goal 16). Mobiles also drop their own template loot when looted. |
| Announcements | `galaxy = true` uses `broadcastToGalaxy`, otherwise system messages to players in range. GM testers also get `wev-start/wave/end/reward` lines. |
| Schedule | `schedule.lua` (shipped `enabled = false`): chance per 15-min check, hours, cooldown, one scheduled event at a time, 90 min gap, only with a player within 1,500 m. Never catches up downtime. |
| Restart | State lives in shared memory; a restart drops the run and its mobiles (not saved). No reward, nothing to clean up. Matches the offline-time policy (row 10: nothing advances). |
| Kit | `swg event check` checks templates, loot groups, numbers; it only reads files from the checkout's `defs/` by name. Scenarios start events with `"events": [{"run": name}]`, which also sends the checkout copy. |

### Gaps a boss needs

| # | Gap | Why it matters | Can Lua do it? |
|---|---|---|---|
| G1 | **No "boss" mobile**: the event ends only when every mobile is dead | Killing the boss must win the fight (and clear its adds) | Yes, runner change |
| G2 | **No health phases** (spawn adds / announce at 75/50/25 %) | The core of a boss fight | Yes: poll `CreatureObject:getHAM(0)` / `getMaxHAM(0)` each 2 s tick |
| G3 | **No scaling** to the party | A template sized for 4 players is a slog for 1 + companions | Yes: `setMaxHAM`/`setHAM` on pools 0/3/6 at spawn. `AiAgent:setLevel` also exists but refills HAM, sets action/mind to health/100 and may not reach weapon damage (it does not call `setWeaponStats`): test before use |
| G4 | **No enrage** | A long, safe kite should still fail | Partly today: a wave with `after = "time"` spawns adds on a timer, but it keeps the event alive after the boss dies (see G1). Proper: an `enrage` block |
| G5 | **No wipe/fail rule** besides `duration` | If everyone dies or leaves, the boss stands there until it expires | Yes: no living participant in range for N s -> `failed`, despawn, announce |
| G6 | **Participation = being in range** | An AFK onlooker gets the same reward | Yes: `createObserver(DAMAGERECEIVED, ...)` on the boss (used by `deathWatchBunker.lua`); a pet attacker maps to its owner with `getOwner()` |
| G7 | **Companions earn nothing** and do not count | Goal 2: companions are part of the party | Count them for scaling (group members / pets owned by a participant); credit their damage to the owner. A reward to the alt itself needs C++ (it is offline) |
| G8 | **Same reward for all**, no "boss drop" | A boss wants one good roll per participant, plus a rare | Yes: per-participant `loot` already rolls per player; add a `bossLoot` table rolled once per eligible player, and a full-inventory check (`createLoot` fails quietly today) |
| G9 | **No lasting news** | Goal 4 HoloNet: "the Brood Mother fell to X" | Yes: append to `<bin>/world_events/holonet.json`, show at login through `PlayerTriggers:playerLoggedIn` (stock Lua file, owner OK) and/or `sendMail` |
| G10 | **No leash/reset rule** | A boss pulled far away may walk home or get stuck in terrain | Check Core3's AI leash on a `spawnMobile` creature in the sandbox; runner can teleport it back to the centre if > `range` |
| G11 | **`swg event check` cannot read a file outside the checkout** and ignores the new keys | Drafts cannot be checked by the CLI; a typo in `boss` would pass | Kit change: `check --file <path>` and checks for the `boss` block |
| G12 | **No test hook for health %** | Scenarios can only `/kill`, so phases cannot be reached in a test | Runner test command `<seq>|boss|<run>|hp|<pct>` from the queue (GM-only, like the `wev-` lines), and a kit step for it |

## 2. Boss concepts

All templates are real `MMOCoreORB/bin/scripts/mobile` files in this checkout; stats from those files.

### A. The Kimogila Brood Mother (Lok) - first boss

A huge kimogila has nested near the ruins of Kimogila Town and her hatchlings swarm anyone who comes close.
Lok's kimogila are classic pre-CU hunting targets, and the adds come from the same family.

| Role | Template | Stats (level, HAM, damage) | Loot group in template |
|---|---|---|---|
| Boss | `mobile/lok/giant_kimogila.lua` (`giant_kimogila`, scale 1.15) | 139, 65-80k, 875-1460 | `kimogila_common` |
| Adds | `mobile/lok/kimogila_hatchling.lua` (`kimogila_hatchling`, scale 0.5) | 22, 4.1-5k, 210-220 | `kimogila_common` |
| Enrage adds | `mobile/lok/kimogila.lua` (`kimogila`) | 95, 22-27k, 630-970 | `kimogila_common` |
| Group tier boss (option) | `mobile/lok/giant_dune_kimogila.lua` (`giant_dune_kimogila`, scale 1.3) | 153, 81-99k, 895-1500 | `giant_dune_kimo_common`, `kimogila_common` |

Spot: `lok` -60, 2950, about 240 m north of `lok_kimogila_town` (-81, 2709, a 100 m NOSPAWNAREA), so the town's
own statics stay out of it. Confirm on the Hub map before use.
Fight: 75 % -> 3 hatchlings, 50 % -> 4 hatchlings ("the brood answers her call"), 25 % -> 2 hatchlings and she
"heals" back 5 % once; enrage at 15 min: 2 adult kimogila and her level +20 % (if G3's `setLevel` test passes).
Rewards: `kimogila_common` 2 rolls at level 139, `armor_attachments` / `clothing_attachments` 25 % each,
2,500 credits; boss roll: `giant_dune_kimo_common` 20 % (the rare).

### B. The Nightsister Rite (Dathomir)

A Nightsister Spell Weaver performs a rite in the open outside the stronghold, guarded by initiates; at half health
she calls a tamed rancor. Fits Dathomir's pre-CU Nightsister content; the stronghold boss (`nightsister_elder`,
level 278) stays the end-game target and is not used.

| Role | Template | Stats | Loot |
|---|---|---|---|
| Boss | `mobile/dathomir/nightsister_spell_weaver.lua` | 107, 24-30k, 645-1000, HEALER | `nightsister_tier_4` |
| Adds | `mobile/dathomir/nightsister_initiate.lua` | 60, 11-14k, 445-600 | `nightsister_tier_2` |
| Phase 50 % | `mobile/dathomir/nightsister_rancor.lua` | 55, 10-12k, 395-500 | `rancor_common`, `armor_all`, `weapons_all` |
| Group tier (option) | `mobile/dathomir/nightsister_protector.lua` as boss | 131, 50-61k, 770-1250 | `nightsister_tier_4` |

Spot: `dathomir` near -3700, -300 (outside the stronghold's 300 m NOSPAWNAREA at -4052, -161); pick on the map.
Note: the spell weaver is already a POI spawn (`screenplays/poi/dathomir_nightsister_labor_camp.lua`); the event copy
is renamed ("Weaver of the Rite") and is separate.

### C. The Return of Nyax's Visionary (Corellia) - lower-level boss

Nyax's cult surfaces outside its bunker: a Visionary preaches to a crowd of fanatics and the zealots come in waves.
This is the boss for younger characters (level 20-30 content); the real `lord_nyax` (level 129) is already the
cave boss in `screenplays/caves/corellia_lord_nyax_cult.lua` and stays there.

| Role | Template | Stats | Loot |
|---|---|---|---|
| Boss | `mobile/corellia/visionary_of_lord_nyax.lua` | 31, 8.3-10.1k, 280-290 | `followers_of_lord_nyax_tier_1` |
| Adds | `mobile/corellia/fanatic_of_lord_nyax.lua`, `zealot_of_lord_nyax.lua` | 20-25, 4-5.5k | same |
| Phase 25 % | `mobile/corellia/fiend_of_lord_nyax.lua` | 29, 5-6.1k, 305-320 | same |

Spot: `corellia` around 1400, -650, outside the `lord_nyax_hard` spawn area (1650, -500, r 175).

## 3. Tuning: solo + companions vs a small group

How companions scale (read from `AccountCompanionManager.cpp` 1044-1062 and `PlayerManager::calculatePlayerLevel`):
- A companion is an AI stand-in for the alt. Its **level** is the alt's combat level, which Core3 caps at **25**
  (`min(25, combat_difficulty/100 + 1)`); its damage is the `account_companion` template's (90-110 at level 10)
  scaled to that level. Its **HAM** is the alt's own pools. It uses the alt's specials, heals (medic alts), taunts.
- So a companion is tanky like a player but hits like a level-25 NPC: roughly a quarter to a half of a master's
  damage (estimate; measure in the sandbox). Companions cannot be called in combat, so they must be out before
  the pull.
- Companions join the owner's group as pets; `getGroupSize()` counts them.

Scaling rule (runner feature G3), counted when the boss spawns and again at each phase:
`party = players in range + their companions out`, then
`boss HAM = template HAM x (0.35 + 0.65 x min(players,4)/4 + 0.10 x companions)`, capped at 1.0 x template, and
adds per phase `= base + 1 per extra player`. For Brood Mother that gives:

| Party | Boss HAM (giant_kimogila ~72k) | Hatchlings per phase | Enrage |
|---|---|---|---|
| 1 player | ~36k (0.51) | 3 / 4 / 2 | 15 min |
| 1 player + 2 companions | ~51k (0.71) | 3 / 4 / 2 | 15 min |
| 3-4 players (+ companions) | 72k (1.0, capped); use `giant_dune_kimogila` tier above 3 players | 5 / 6 / 4 | 12 min |

Target time to kill: 6-10 min for a master + 2 companions. All numbers are first guesses for the sandbox.

## 4. Spawn rules

- Started by the owner (`swg event run`) or the schedule. Schedule entry for a boss: `chance = 15`,
  `hours = {18, 24}`, `cooldownMinutes = 1440` (once a day at most), plus the existing rules (player within
  1,500 m, one scheduled event at a time, 90 min gap, no catch-up).
- One run of a given boss at a time (new runner check: refuse a `run` if that name is active).
- `galaxy = true` for the start ("the Brood Mother has been seen near Kimogila Town"), so a solo player hears it
  anywhere; the 1,500 m rule means a scheduled one only starts near someone.
- Warning lead time: the boss spawns `delay = 60` s after the start announcement, so companions can be called.

## 5. Rewards

- Eligible = a player who damaged the boss or its adds (G6), or whose companion did, and is online and within
  `range` at the end. Onlookers get nothing but the news.
- Per eligible player: `credits`, rolls on `loot` (existing groups, see the concepts), one roll on `bossLoot`.
  The template's own loot stays on the corpse as usual (and Looting companions pick it up).
- Full inventory: check free slots first; if full, skip that item, tell the player ("your inventory was full")
  and log it. Never drop it on the ground.
- Companions: count toward scaling and eligibility; their alt gets nothing directly for now (would need C++;
  goal 2 step 4 covers companion loot).
- Daily lockout per character (screenplay data `wev_boss_<name>` = day number) so repeated forced runs do not
  farm the boss reward; GM testers skip it. Every credit and item is logged (goal 16).

## 6. Announcements and HoloNet

- Start / phases / enrage / finish / fail text in the event file (`announce` plus per phase `announce`).
- HoloNet (goal 4 suggestion): on `done` or `failed` the runner appends one line to
  `<server bin>/world_events/holonet.json` (last 20: time, title, outcome, names). Shown:
  1. at login, by one call added to `PlayerTriggers:playerLoggedIn` (stock file: owner OK), as a system message
     with the last 3 entries newer than the player's last login;
  2. optionally a `sendMail` to participants ("HoloNet: the Brood Mother is dead").
  The file survives restarts; the `swg event status` command can show it too.

## 7. Failure, cleanup, restart

| Case | What happens |
|---|---|
| Boss killed | `done`: adds removed, rewards, finish text, HoloNet entry |
| `duration` runs out (Brood Mother: 25 min) | `expired`: everything removed, expire text, HoloNet "she slipped back into the hills" |
| Wipe (G5): no living eligible player in range for 90 s | `failed`: boss heals to full and despawns after 30 s, fail text. Ends early instead of idling to the timer |
| Boss leashed > `range` from the centre (G10) | runner moves it back to the centre and clears its defenders |
| `swg event stop` | `stopped`, removed, no reward |
| Server restart / crash | Run lost, mobiles not saved, no reward, no catch-up (offline-time policy row 10). The schedule waits its first-check time |

## 8. Runner features to add, in order

1. **Boss spawn + end on boss death** (G1): `boss = { wave = 1, spawn = 1 }` marks one spawn; when it dies the
   event ends `done` and the other mobiles are removed. Status and `wev-boss <name> hp=<pct> phase=<n>` test line.
2. **Health phases** (G2): `boss.phases = { { at = 75, announce, spawns, heal } }`, polled each tick, each fires once.
3. **Wipe rule** (G5) and **one run per name**.
4. **Party scaling** (G3, G7 counting): HAM scale formula from `boss.scale`; extra adds per player.
5. **Enrage** (G4): `boss.enrage = { after, announce, spawns, levelScale }` (`levelScale` only after the
   `setLevel` sandbox test).
6. **Contribution + boss loot + daily lockout** (G6, G8), including the full-inventory message.
7. **HoloNet file + login line** (G9).
8. **Kit**: `swg event check --file`, checks for the `boss` block, Hub form fields, the `boss|hp` test command (G11, G12).
9. Leash guard (G10) if the sandbox shows the boss wandering.

Steps 1-3 make the first boss playable; 4-6 make it fair for solo + companions; all of it is Lua in the runner and
kit Python. No C++ needed unless companions' alts should get their own reward.

## 9. Testing

`DevKit/state/drafts/scenarios/events/kimogila-brood-mother.json`: start, boss spawn line, phase lines through the
`boss|hp` test hook, boss kill -> `done`, adds removed, reward lines, and a second scenario run for the wipe rule.
The runner logic should first pass offline against the fake server (as the 20/20 runner checks did), then in the
sandbox, then live with the owner's OK.

## Owner decisions needed

1. OK to add features 1-3 (then 4-6) to the runner in the checkout, and to install it on the server (one restart).
2. OK to put `kimogila_brood_mother.lua` into `defs/` and run it (`swg event run`) on live or in a sandbox.
3. Reward size (2,500 credits + rolls) and a once-a-day lockout: right for this server?
4. HoloNet: OK to add the login line to the stock `PlayerTriggers:playerLoggedIn`?
5. Add the boss to the schedule later, or keep it hand-started?
