# Businesses v3: draft (suggestion for the owner)

Status: **(suggested)** by Claude, 2026-12-10 night; a plan for the owner to accept, change or drop.
**Update 22:00:** part (a), the upgrade tracks, is **built in the checkout** (not deployed, not run in game; unit tests
pass). Differences from the text below: `BusinessUpgrades` is a *list* of tracks with a `key` field (like
`BusinessTypes`), and picking a row in the Upgrades list starts the build at once (the list's Start button is the
confirmation; the row shows the cost and time). GM: `/server business upgrade <oid> <track> <level>`. Part (b) is not
built. Builds on v2 (`BUSINESS-V2.md`), whose hourly `BusinessManager::operate()` pass is the one
place everything below plugs in. Aim: as little new C++ as possible, numbers in `business_types.lua`.

Two parts: (a) upgrade tracks (`BUSINESS-PROGRESSION.md` section 3, layer 2), (b) "act up close": Living World
residents visit a player's Cantina when its owner is near.

---

## (a) Upgrade tracks

### What the owner gets

Three general tracks to start with (the other two in PROGRESSION, Reach and Security, have nothing to act on yet):

| Track | Each level | At level 5 |
|---|---|---|
| **Efficiency** | upkeep -8 % | -40 % upkeep |
| **Capacity** | patrons an hour and daily cap +10 % (income types only) | +50 % |
| **Prestige** | milestone progress +10 % (the per-tier counters, not lifetime totals or the ledger) | +50 % |

- **Level <= tier** (a tier III business can have tracks up to 3). Tier V is the top for both.
- A level costs **credits from the treasury** (a sink, written to the ledger) and takes **build time**. One build at
  a time per business; the business keeps running meanwhile.
- **Build time counts only while the server runs** (same rule as upkeep: frozen while stopped), so downtime never
  finishes a build. No build may start while upkeep is overdue; a build in progress pauses while in debt.
- No refunds, no cancel in v3 (open question below).

### Lua schema (`business_types.lua`)

```lua
-- Upgrade tracks (v3, BUSINESS-V3). `effect` is what the C++ applies; `perLevel` is the change per level.
BusinessUpgrades = {
	efficiency = { name = "Efficiency", effect = "upkeep", perLevel = -0.08,
		description = "Cheaper running costs: less upkeep every week.",
		levels = {
			{ cost = 20000, hours = 1 },
			{ cost = 60000, hours = 4 },
			{ cost = 150000, hours = 12 },
			{ cost = 350000, hours = 24 },
			{ cost = 800000, hours = 48 },
		},
	},
	capacity = { name = "Capacity", effect = "income", perLevel = 0.10, needsIncome = true,
		description = "More seats and staff: more customers an hour and a higher daily limit.",
		levels = { --[[ same shape ]] },
	},
	prestige = { name = "Prestige", effect = "milestones", perLevel = 0.10,
		description = "Word gets around: milestones fill faster.",
		levels = { --[[ same shape ]] },
	},
}

-- In a type (optional): which tracks it offers, in menu order. Missing = every track whose needs it meets
-- (capacity needs an `income` table, so the Mining Company gets efficiency and prestige).
upgrades = { "efficiency", "capacity", "prestige" },
```

Unknown `effect` values are ignored with a log warning, so a writer can add a track's data before its C++ exists.
`swg business check` would gain: levels 1-5 present, costs ascending, hours > 0, perLevel within -0.9..+2, type
`upgrades` naming known tracks.

### Formulas (L = the track's level, 0-5)

```
upkeepPerWeek   = tier.upkeep          * max(0, 1 + efficiency.perLevel * L_eff)      -- 10,000 -> 6,000 at L5
patronsPerHour  = tier.patronsPerHour  * (1 + capacity.perLevel * L_cap)              -- 12 -> 18
dailyIncomeCap  = tier.dailyIncomeCap  * (1 + capacity.perLevel * L_cap)              -- 7,000 -> 10,500
milestone gain  = amount               * (1 + prestige.perLevel * L_pre)              -- per-tier counters only
```

Prestige rounds with a milli carry like upkeep, so small amounts aren't lost. It applies to every per-tier counter
except `credits_invested` (it would make deposits count more than they are). Lifetime totals, `creditsEarned` and
the ledger always get the real amount.

Balance check, Cantina tier V with everything at 5: income cap 60,000 -> 90,000 a day, upkeep 140,000 -> 84,000 a
week. The three tracks together cost about 3.5M credits and two weeks of server time: a real sink, but the owner
should set the numbers.

### C++ (small)

| Where | Change |
|---|---|
| `BusinessManager.h` | `class BusinessUpgradeTrack { key, name, effect, perLevel, needsIncome, Vector<{cost, hours}> levels }`; `VectorMap<String, Reference<..>> upgradeTracks`; `BusinessType::upgrades` (Vector<String>). `MENU_UPGRADES = 239`. |
| `loadTypes()` | read `BusinessUpgrades` and each type's `upgrades` (about 40 lines, same style as tiers). |
| `BusinessDataComponent.h` | `upgradeKeys` / `upgradeLevels` (parallel vectors, like counters), `buildTrack` (String), `buildLevel` (int), `buildSecondsLeft` (uint64), `prestigeCarryMilli`. New serialized fields load as empty/0 on old saves. |
| `operate()` | three multiplications where `tier->upkeep`, `tier->patronsPerHour` and `tier->dailyIncomeCap` are read today; `addToCounter` for milestones goes through one helper `addProgress(key, amount)` that applies Prestige; at the end, if a build runs and there is no debt, `buildSecondsLeft -= min(left, running)`; at 0: level up, log line, owner notified, ledger nothing (the cost was taken at the start). |
| `recordHarvest()` | use the same `addProgress` helper, so Mining gets Prestige too. |
| menu | "Business -> Upgrades" (239): SUI list, one row per track. Picking a row opens a confirm box. |
| `ServerBusinessCommand.h` | `/server business upgrade <oid|target> <track> <level>` (set a level, tests) and `simulate` already moves builds forward. |

Ledger: new flow `business_upgrade` (creditsDestroyed = cost, detail "efficiency 3"). The DevKit ledger tool already
accepts unknown flows; add it to its sink list.

Estimate: 250-350 lines of C++ in the existing files, no new ones; the rest is Lua data.

### Menu flow

1. Terminal radial -> Business -> **Upgrades**.
2. SUI list, title "Upgrades (tier III: up to level 3)". Rows:
   - `Efficiency 2/5: upkeep -16 %. Next: level 3, 150,000 credits, 12 h`
   - `Capacity 3/3: patrons and cap +30 % (raise the tier for more)`
   - `Prestige 0/5: building level 1, 40 min left` (while a build runs, other rows say "one build at a time")
3. Pick a row -> message box "Start Efficiency level 3? 150,000 credits from the treasury now; ready after 12 h of
   server time." OK / Cancel.
4. Refusals (system message, like tier up): "Pay the overdue upkeep first (...)", "The treasury needs N credits for
   this.", "Raise the tier first: level can't exceed tier.", "Another upgrade is being built (Prestige 1, 40 min
   left)."
5. Overview gains a line: `Upgrades: Efficiency 2, Capacity 3, Prestige 0. Building: Prestige 1 (40 min left).`
6. When a build finishes: log line and, if the owner is online, "Testers Cantina: Prestige is now level 1."

---

## (b) Act up close: residents visit your Cantina

### What it should do

While the owner is within about **100 m** of the HQ of their **Cantina and Casino** (later any income type), a few
Living World residents walk in as patrons: they sit, drink, dance, chat and greet the owner like they do in the Mos
Eisley cantina. They leave when the owner has been gone for a couple of minutes. The visits are part of the
business's patrons, **not extra income**: the next pass counts them inside the simulated patron number.

### What the Living World has today (`custom_scripts/living_world/`, LAYER-1-SPEC.md)

- `director.lua` (`LivingWorldDirector`): one screenplay. At start it puts an **active area** on each venue's
  building (`spawnAreas`, `ENTEREDAREA`/`EXITEDAREA`); a venue is awake while a player is inside, plus a 120 s grace.
  A 30 s tick (`update`) re-plans and spawns/despawns. Spawning is `spawnMobile(planet, "lw_res_<id>", 0, x, z, y,
  heading, cellID)` with respawn 0, a custom name, and an activity (dance, music, mood). Live residents are tracked in
  shared memory (`lw:live:<rid>`, `lw:rid:<oid>`, `lw:at:<rid>`), cleaned at start. Caps: `maxLive` 40.
- `schedule.lua`: `LivingWorldSchedule.assign(roster, venues, t)` decides who is online this shift and gives each a
  venue spot, or none ("elsewhere": online but not at a venue).
- `venues/mos_eisley.lua` and `rosters/mos_eisley.lua`: **generated by DevKit `swg living gen`**: fixed cell object
  ids and hand-placed spots for the Mos Eisley cantina, starport etc. One city, one planet (`planet()` returns the
  venue file's planet).
- Chat and memory: `greet`, `remember`, `idleChat`, replies to spatial chat; work for any live resident.

### What is missing

1. **Venues are static.** Spots are keyed to fixed Mos Eisley cell ids. A player HQ has its own cell ids and is
   placed anywhere. Needed: **guest venues by building template**, with spots in cell-number coordinates
   (`player/city/cantina_tatooine`, `cantina_corellia`, `cantina_naboo`, the large houses and guild halls), generated
   once by `swg living gen --guest` from each template's interior and written to `venues/guest.lua`. At run time
   `BuildingObject(pHq):getCell(n)` (exists in `LuaBuildingObject`) turns cell number into the cell oid.
2. **The director can't see businesses.** There is no Lua binding for BusinessManager. Smallest bridge: C++ writes
   one string to Director shared memory whenever the registry changes and at each `runAllPasses`:
   `solo:bizHq` = `"<buildingOid>:<terminalOid>:<ownerOid>:<typeKey>:<tier>;..."` for open income-type businesses
   (DirectorManager already has the shared-memory store; a small `writeStringSharedMemory` helper may be needed on
   the C++ side, since only the Lua side writes today). About 20 lines of C++.
3. **Wake on the owner, not on any player.** The director reads `solo:bizHq` each tick, keeps one active area
   (radius 100) per HQ on the HQ's planet, and wakes the guest venue only when the entering creature's oid is the
   owner's. `spawnMobile` already takes a planet name, so other planets work; the roster stays Mos Eisley's.
4. **Who visits.** Only residents that are online this shift and **not** placed at a venue by `assign` (the
   "elsewhere" ones), so nobody is in two places. Count by tier: 2 / 3 / 4 / 5 / 6, within `maxLive`. Each stays
   10-30 min (hash of resident id and day, like the schedule) and is then replaced by another eligible resident.
5. **Counting visits (no double income).** Each time a visitor arrives, the director adds 1 to
   `biz:visits:<terminalOid>` (shared memory). In `operate()` the C++ reads and resets it:
   `patrons = max(simulatedPatrons, seenVisitors)`. Income comes from `patrons` exactly as in v2, under the same
   daily cap, so a visitor never earns on top of a simulated patron. The pass log gains "N of them came in while you
   were there". About 15 lines of C++.
6. **Cleanup and config.** Visitors use the existing `lw:live:*` keys, so restart cleanup already covers them.
   `config.lua` gains `businessVisitors = { enabled = false, radius = 100, perTier = { 2, 3, 4, 5, 6 },
   stayMinutes = { 10, 30 } }`. `lw status` and the DevKit Living World tab list guest venues.

### Order of work

1. DevKit: guest spot generator for the three city cantina templates (and a test scenario: owner walks in, 2+
   residents named from the roster appear in the HQ, leave after the owner goes).
2. C++: `solo:bizHq` writer and the `biz:visits` read in `operate()` (with `/server business info` showing the last
   `seenVisitors`).
3. Lua: guest venues in the director (`spawnAreas` for HQs, owner check in `onEnter`, visitor pick, arrival counter).

## Open questions for the owner

- Upgrade costs and build times: right ballpark? Should builds also need crafted parts (PROGRESSION says yes)?
- Cancel a build: no refund, half, or not allowed?
- Should Prestige also speed up Mining, or only income types?
- Visitors: only the Cantina and Casino first, or the Troupe and Clinic too once they're on? Should visitors be
  allowed when other players (friends) are near but the owner isn't?
- Should seen visitors earn a little **more** than simulated ones (a "the owner is here" bonus), or exactly the same
  (this draft)?
