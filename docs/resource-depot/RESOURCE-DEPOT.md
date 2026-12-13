# Resource Depot (draft for owner review)

Owner's idea, 2026-12-07: a structure you place in a city or anywhere else that holds almost unlimited resources and
acts as a hub for resources coming in and going out. It ties into businesses (GOALS.md goal 5) and player cities
(goal 19).

**Owner's decisions (2026-12-07):** no limit on how many depots a character owns; a **datapad item** links the
depot to other things; storage is **unlimited**; **no tiers**: you place it and it works; depots **can't be raided or
robbed**; the datapad item gives a **view-only** look at stock from anywhere. Everything else below is **(suggested)**.

**More decisions (owner, 2026-12-07):** the **garage model, and the player picks the style** (Corellia, Naboo or
Tatooine); deeds are sold by the **structure deed vendor for about 50,000 credits**; the depot and businesses are
built **in parallel**.

## 1. Why it's needed

In the current game a resource stack holds at most 100,000 units (`ResourceContainer::MAXSIZE`), and every stack is
one item that counts against a house's item limit. A crafter or a mining business fills houses with crates. Harvester
hoppers are small and have to be emptied by hand.

## 2. What it is

- A **placeable structure** from a deed, anywhere structures can go, or inside a player city (where it pays city
  tax like other structures). It takes no lots, so owning many is fine.
- **Storage is a ledger, not items**: the depot keeps "resource spawn → units", so there are no stacks and no
  item-limit cost. A million units of one iron is one line. Resource stats stay with the line, even after the spawn
  leaves the galaxy. Totals are 64-bit numbers, so in practice there's no limit.
- **No tiers**: every depot has every feature from the start.
- **Upkeep** like other structures (a small credit sink); suggested low and flat.
- **Safe**: never raided, robbed or decayed into losing its contents. If upkeep runs out, it stops taking resources
  in, but nothing is lost.

## 3. Look

The client needs an existing building for the depot (or a custom TRE, see below). Sizes from the server templates:

| Model | Footprint | Notes |
|---|---|---|
| Player garage (Corellia, Naboo, Tatooine styles) | 5 × 5 | **Recommended.** Looks like a warehouse with a big bay door; three planet styles; same footprint as a factory. Today only cities can place them, and few do, so it won't be confused with much. |
| Factory (furniture, food, etc.) | 5 × 5 | Same size as the garage, but every crafter knows it as a factory: confusing. |
| Generic guild hall | 7 × 8 (5 lots) | Larger, and reads as a guild hall. |
| Merchant tent | small | Good for a small "field depot", but looks temporary. |

Using the garage model doesn't touch real garages: the depot gets its own server template and deed that point to the
garage's client model, with the name "Resource Depot". The deed could offer the three styles, or pick the style of
the planet you place it on.

Later option: a custom TRE (the DevKit can build them) could give the depot a different existing model, such as a
storage-tank or cargo-container static from the world, without changing anything else.

## 4. The datapad link item

- Placing a depot puts a **Depot Link** in your datapad (one per depot, named after it; you can rename it).
- Use it from the radial menu on a harvester, factory, business HQ, vendor or city terminal: "Link to depot ...".
  Unlink the same way. One structure links to one depot at a time.
- The datapad item also opens a **view-only** list of that depot's stock from anywhere (owner, 2026-12-07);
  depositing and withdrawing happen at the depot.

## 5. The depot terminal

- A list grouped by resource class (minerals, chemicals, flora, creature, energy, water and so on), with search and
  sorting by any stat (OQ, CD, CR and the rest).
- **Deposit**: one stack, all stacks of a type, or everything in your inventory.
- **Withdraw**: any amount, which comes out as normal stacks in your inventory.
- **Log**: what came in and went out, when, and from or to where (harvester, business, player, bot buyer).
- Alerts: "harvester X stopped", "low on Y" (by mail or a terminal message).

## 6. Coming in

- **Linked harvesters** empty their hoppers into the depot automatically (on a timer or when full), so they never stop
  because the hopper is full.
- **Mining or gas business** output goes to the depot (goal 5).
- **Buy orders**: post "buying iron with OQ 800+, up to 50,000 units at N credits each"; Living World bot crafters and
  harvesters (goal 3) fill them over time.
- Manual deposits, by you, co-owners or guildmates (with permission).

## 7. Going out

- **Linked factories** pull their ingredients straight from the depot, so long factory runs don't need you to load
  hoppers.
- **Crafting nearby**: a crafting station in the same building, or within a set range, can use depot resources
  directly.
- **Sell orders**: a depot vendor sells resources to players and bot crafters at your price; this feeds the Trading
  House business and the bazaar economy.
- **Business supply chains**: a Manufacturing business draws its materials from a linked depot.
- **City projects** (goal 19) take their resources from a city depot.

## 8. Access and sharing

- Owner, co-owners and guild-owned depots, the same as businesses.
- Permission levels: admin, deposit and withdraw, deposit only, or a daily withdrawal limit.
- A **city depot** run by the mayor, where citizens deposit for city projects.
- Later: move resources between your own depots (a fee and a short delay, or carried by Space Trading, goal 5).

## 9. Ties to other goals

- Goal 5 (businesses): a depot can be a business's resource hub; Mining Company and Trading House get bonuses when
  they're linked to one.
- Goal 11 (offline time): linked harvesters keep filling the depot while you're away, by the offline rules.
- Goal 16 (economy accounting): every unit in or out is logged, so resources created and removed can be tracked.
- Goal 13 (protected baseline): normal harvesters, factories, garages and resource stacks keep working exactly as now.

## 10. How it could be built (notes)

- A new building type in Core3 with a depot terminal inside, storing the ledger as persistent data
  (spawn id → units). It needs some C++: resource spawns must stay valid while a depot holds them, and harvesters and
  factories need hooks. The terminal menus are SUI windows; the link item is a datapad control device.
- Ledger units are only turned into real stacks at the moment of withdrawal, so huge totals never become thousands
  of objects.
- v1: deed and placement, datapad link item, deposit and withdraw, search by stat, linked harvesters, log. Factories,
  orders, sharing and moving between depots come later.

## 11. v1 as built (Claude, 2026-12-07; live on the server since 2026-12-07)

**C++** (`MMOCoreORB/src/server/zone/objects/structure/depot/`):
- `ResourceDepotDataComponent`: the ledger (spawn id → units, 64-bit), linked harvesters, a 200-entry log and
  in/out totals. Saved with the depot. Units only become stacks at withdrawal.
- `ResourceDepot`: every action. Terminal radial **Resource Depot**: Stock / Withdraw (pick a line, enter an
  amount; stacks of up to 100,000, as many as fit in the inventory, the rest stays in the depot), Deposit a stack,
  Deposit all resources, Search by stat (11 stats, best first), Linked harvesters, Collect from harvesters now, Log,
  Get Depot Link (re-issues a lost link; one per depot).
- `ResourceDepotZoneComponent`: when a depot enters the world it starts the harvester sweep (first after 1 minute,
  then every 10 minutes) and, the first time, puts the **Depot Link** in the owner's datapad.
- `DepotLinkMenuComponent` + `DepotLinkDataComponent`: the datapad link; "View depot stock" works from anywhere
  (view only, with stat search).
- Harvesters: with a Depot Link in the datapad, a harvester's Structure Management menu offers **Link to Resource
  Depot** (a list if you have several) and, once linked, **Unlink** (one last sweep first). New saved field
  `HarvesterObject.linkedDepotID`. The sweep runs the harvester's normal hopper update, then moves every hopper line
  into the ledger; a harvester that stopped with a full hopper still has to be restarted by hand.
- Only the depot's admin list can use it. `/destroyStructure` is refused while the depot holds anything. When a
  depot is destroyed, its Depot Link is removed and its harvesters and business are unlinked
  (`ResourceDepot::notifyDepotDestroyed`, called from `DestroyStructureTask`). A destroyed depot gives no deed back
  (not redeedable with 0 upkeep).
- Accounting (goal 16): deposits and withdrawals move existing units (no new resources); harvester output counts
  as it did before (the harvester extracts it). Log lines name the player or harvester.

**Lua and client files:** DevKit mod `DevKit/mods/solo_economy`, shared with businesses (made with `swg tre newobject` + `finish`): 3
building templates (garage model per style, `ResourceDepotZoneComponent`, `ResourceDepotDataComponent`, 0 lots, no
upkeep, all 10 ground planets, no city needed), 3 deeds, the Depot Link data item, names and descriptions, and the
CRC table. Structure deed vendor: new category "Resource Depots", 50,000 credits each.

**Choices made while building (owner may change):**
- **No upkeep in v1** (`baseMaintenanceRate = 0`, like the garage): with upkeep, the stock structure decay could
  destroy a depot, which breaks "never lost". The deed price is the sink. Upkeep that only pauses intake can come later.
- Not city-registered: a depot in a city needs zoning rights like any house, but pays no city tax yet.

**Deployed 2026-12-07** (owner OK; backup `20261207-082838-before-depot-businesses`): `solo_economy.tre` on the
client (`searchTree_00_27`) and first in the server's TreFiles, server Lua installed, core3 and core3client rebuilt.
Two server fixes were needed on the way:
- `post14_houses` loot schematics used the old `objectMenuComponent = {"cpp", ...}` form; this core reads a string,
  so the template load threw and stopped, and **no template after it loaded** (the rest of post14_houses and all of
  solo_economy). Fixed in the 25 files; `custom_scripts/object/serverobjects.lua` now includes solo_economy first.
- The server kept the string tables it read on its first start, so new names were blank in server messages.
  `config.lua` now sets `TreManager.ReloadStrings = true` (reloads string/en at every start, about 3 s).

Test `DevKit/scenarios/depot/basic.json` passes (9/9). Not yet tested: harvester link and sweep, stat search,
restart with stock in a depot.

## 12. Open questions for the owner

- ~~Look~~: garage, player picks the style (2026-12-07).
- Upkeep: keep none (as built), or a small upkeep that only pauses intake when unpaid?
- Should depots in a city pay city tax (registers it with the city like a commercial building)?
