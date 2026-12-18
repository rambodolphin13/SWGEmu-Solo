# Businesses: Types and What They Do

Status: **draft for owner review** (2026-12-06). Goal 5 in `GOALS.md` (top of the SWGEmu folder).
Related goals: 2 (companions), 3 (Living World bots), 11 (offline-time rules), 16 (economy accounting),
17 (card game), 18 (gambling).

Nothing here is approved for building yet. Numbers are placeholders to be tuned.

---

## How every business works (shared rules)

- **HQ = a building you already own.** A house, guild hall, city cantina, theater, medical center, etc. Making it an
  HQ adds a **business terminal**; the building keeps its normal use. The building limits which types it can host.
- **Combined businesses.** Where two types belong together, one HQ runs both as a single business with one terminal,
  one staff roster, one warehouse and one set of books (each side's income still shown). The first and main pairing
  is **Cantina + Casino** (owner, 2026-12-06). Other natural pairs: Manufacturing + Trading House (make and sell),
  Mercenary Company + Medical Clinic (field hospital), Smugglers' Guild + Space Trading Company (space smuggling),
  Hunters' Guild + Creature Ranch. A combined business counts as one business toward any limit.
- **Linked structures.** Harvesters, factories, vendors and other structures are assigned to the business from their
  own menu. They keep working normally; the business also uses their output. One business per structure; unlinking
  returns it unchanged.
- **Staff.** Hire Living World bots, or assign companions. Staff show up and work at the buildings when you're
  nearby, and are simulated when you're away. Staff have a role, a skill level and wages. Better staff = more output.
- **Tiers I–V** (see *Tiers and milestones* below). Credits alone never buy a tier.
- **Stock.** Each business has a warehouse (in the HQ) holding resources and goods. Businesses you own can supply each
  other (see *Supply chains*).
- **Reputation.** Each business earns a reputation (local, then galactic). Higher reputation brings more customers,
  better contracts and HoloNet mentions.
- **Reports.** The terminal shows income, costs, stock, staff and recent happenings; the HoloNet carries the big ones.
- **Events.** Each type has its own events (raids, inspections, rush days, famous visitors). Some are just reports;
  some turn into missions you can take on yourself.
- **Credits in and out (goal 16).** Every business lists where its money comes from and where it goes:
  - *Transfers* (moving existing credits): players buying from you, you buying from bots' shops.
  - *Sources* (new credits): bot customers and NPC contracts. Capped and tuned.
  - *Sinks* (credits removed): wages, upkeep, licences, upgrades, insurance, advertising, taxes to NPC factions.
  - A business that's neglected (no supplies, no staff, no visits) slowly loses money: it should pay off when you
    play it, not print credits on its own.
- **Offline time (goal 11).** How much a business does while the server is stopped is set by the goal 11 policy.

## Tiers and milestones (owner, 2026-12-06)

A business climbs from tier I to V. Each tier raises its limits (linked structures, staff, stock, contract rank),
unlocks features, and raises upkeep. **To reach the next tier you need all three:**

1. **Milestones**: goals the business has actually hit at its current tier (deliveries made, contracts completed,
   customers served, reputation reached). Each type's milestones are listed under it below. Milestones only count
   from the current tier, so you can't bank them early.
2. **Upgrade cost**: credits (a sink) plus crafted parts or resources, so crafters matter.
3. **Owner requirement** (tiers IV–V only, suggested): a related skill or rank on the owner or a staff member
   (e.g. Master Merchant for a tier V Trading House, a ranked Bounty Hunter for a tier V Bounty Hunters' Guild).

Suggested pacing: tier II in a few play sessions, tier V a long-term goal of weeks or months. A business can't skip a
tier, and the terminal always shows progress toward the next one ("Contracts: 34 / 50").

Some milestones are **challenges** you do in person (defend the HQ from a raid, win a tournament, lead a contract).
Each tier up to V should have at least one, so leveling a business means playing it, not just waiting.

---

## Business types

Each entry: **HQ** · **Links** · **Staff** · **What it does** · **Earns from** · **Costs** · **Upgrades** ·
**Tier milestones** (examples) · **Events** · **Ties into**.

Overview:

| # | Business | Kind |
|---|---|---|
| 1 | Mining Company | industry |
| 2 | Manufacturing Works | industry |
| 3 | Trading House | trade |
| 4 | Cantina (with Casino side) | hospitality |
| 5 | Casino | hospitality |
| 6 | Entertainment Troupe | hospitality |
| 7 | Medical Clinic | services |
| 8 | Space Trading Company | trade, space |
| 9 | Mercenary Company | guild |
| 10 | Bounty Hunters' Guild | guild |
| 11 | Hunters' Guild | guild |
| 12 | Smugglers' Guild | guild, underworld |
| 13 | Creature Ranch | industry |
| 14 | Property Company | trade |

**Guilds** (9–12) are businesses built around a roster of members who take contracts. They have **ranks** for their
members, a guild hall as the natural HQ, and they fill the "guild" role for a solo player. With friends, a guild
business could optionally be linked to a real player guild so they can join it.

### 1. Mining Company (minerals, gas, chemicals, water, flora, energy)
- **HQ:** any house, guild hall.
- **Links:** harvesters of any kind, generators.
- **Staff:** surveyors, maintenance techs, haulers.
- **What it does:** keeps linked harvesters maintained and powered from company stock; collects their output into
  the warehouse; survey crews report the best current spawns and concentrations on chosen planets; fills bulk
  resource contracts from bot crafters and companies.
- **Earns from:** resource contracts (NPC buyers), selling resources to your other businesses and on the bazaar.
- **Costs:** wages, maintenance, power, survey crews, haulage between planets.
- **Upgrades:** more linked harvesters, cheaper maintenance, wider survey range (more planets), bigger warehouse,
  auto-move harvesters to a better spawn (tier V).
- **Tier milestones:** units harvested, contracts filled, resource types handled, a rare-spawn claim (challenge),
  defending a harvester from raiders (challenge).
- **Events:** raiders hit a remote harvester (defend it), a rare resource spawns (rush to claim it), a spawn runs dry.
- **Ties into:** Artisan/Surveyor/Merchant, Manufacturing (supplies), Space Trading (hauling).

### 2. Manufacturing Works (choose a line)
Lines: **weapons**, **armour**, **droids**, **clothing**, **food and drink**, **furniture and structures**,
**ship parts**. Higher tiers can run a second line.
- **HQ:** any house, guild hall.
- **Links:** factories, crafting stations.
- **Staff:** line workers, foremen, quality inspectors.
- **What it does:** runs your **own** manufacturing schematics on linked factories, pulling resources from the
  warehouse (or your Mining Company); finished goods go to stock, your vendors or open orders. Takes production orders
  from the crafting orders board, cities and bots.
- **Quality rule:** a business never makes items better than your schematic. Your crafting skill sets the ceiling;
  staff only affect speed, waste and how close to the ceiling a run gets.
- **Earns from:** orders, selling to your Trading House, bazaar sales.
- **Costs:** wages, resources, factory upkeep, schematic licences (higher tiers).
- **Upgrades:** more factories, faster runs, less waste, second production line, "brand" (your company name on items).
- **Tier milestones:** items produced, orders delivered on time, average quality reached, a rush order (challenge).
- **Events:** a big order with a deadline, a supply shortage, a rival undercutting you (recurring rival bot).
- **Ties into:** every crafting profession, Mining (input), Trading House and Space Trading (output), crafting orders board.

### 3. Trading House (retail)
- **HQ:** any house (storefront), city buildings in a busy city.
- **Links:** vendors, bazaar terminals (as listing slots).
- **Staff:** clerks, barkers (advertise outside), buyers.
- **What it does:** restocks your vendors from the warehouse, prices goods by rules you set (cost +%, match the
  market, clearance), lists surplus on the bazaar. Bot shoppers walk in and buy.
- **Earns from:** bot shoppers, player buyers.
- **Costs:** wages, vendor fees, advertising (HoloNet ads), bazaar fees.
- **Upgrades:** more vendors, better barkers (more foot traffic), advertising reach, branches in other cities.
- **Tier milestones:** sales made, distinct goods stocked, customers served, shop reputation, a sale day (challenge).
- **Events:** sale days, a shipment arrives late, shoplifting, a famous customer.
- **Ties into:** Merchant, Manufacturing (stock), Space Trading (imports), Living World shoppers, player cities.

### 4. Cantina (with Casino side)
- **HQ:** city cantina, or a house large enough for a bar.
- **Links:** vendors (drinks/food), the cantina's stage, gambling terminals (casino side).
- **Staff:** bartender (droid or bot), entertainers, a bouncer.
- **What it does:** sells drinks and food (from your food-and-drink Manufacturing or bought in); entertainers draw
  customers; players and bots get the normal entertainer benefits (mind wounds, battle fatigue, buffs).
- **Casino side:** every cantina can add a Casino side (see 5) from the start. It is one business: the same terminal,
  staff and books, and the bar and the tables feed each other.
- **Earns from:** drink/food sales and cover charges from bot patrons; tips for performers; the casino's house edge.
- **Costs:** wages, stock, décor upkeep, city tax.
- **Upgrades:** bigger stage, house band, décor (raises patronage), VIP back room (high-stakes tables for the casino).
- **Tier milestones:** patrons served, performances held, cantina reputation, a famous-band night (challenge),
  handling the Hutts' "protection" demand (challenge).
- **Events:** bar fight, a famous band is booked (crowd night), the Hutts demand "protection" (pay, refuse, or deal
  with it), a bounty hunter comes looking for someone.
- **Ties into:** Entertainer/Musician/Dancer, Chef/Brewer (stock), Casino, Living World cantina bots.

### 5. Casino
- **HQ:** usually **part of a Cantina** (owner, 2026-12-06): the cantina and casino run as one combined business, so
  drinkers become gamblers and winners buy rounds. Can also stand alone in a guild hall or large house.
- **Links:** gambling terminals (slots, roulette, Sabacc tables when built), card tables (goal 17).
- **Staff:** dealers, cashiers, security. In a cantina, bartenders serve the tables, entertainers play to both rooms,
  and security covers both.
- **What it does:** runs the tables; bots and players gamble; the house edge goes to the business. Hosts tournaments.
- **Earns from:** the house edge, tournament entry fees, VIP memberships.
- **Costs:** gaming licence (from the city or the Hutts), wages, security, prize pots.
- **Upgrades:** more tables, VIP room, Sabacc and card-game tournaments, high-roller rewards counter, better security.
- **Tier milestones:** credits wagered, tournaments hosted, high rollers served, stopping a robbery (challenge).
- **Events:** a cheat is caught (or not), a high roller breaks the bank, a robbery attempt (defend it, or it becomes a
  heist mission), a big tournament night that draws a crowd.
- **Ties into:** goal 18 (gambling), card game (goal 17), Cantina, Hutt reputation.

### 6. Entertainment Troupe (theater)
- **HQ:** city theater, guild hall.
- **Links:** stages in your cantinas and theater; image design stations.
- **Staff:** dancers, musicians, image designers, a manager.
- **What it does:** puts on scheduled shows; books the troupe at other cantinas (yours or bot-owned) around the galaxy;
  runs an image design salon.
- **Earns from:** ticket sales, booking fees, salon fees.
- **Costs:** wages, costumes and instruments (crafted), travel.
- **Upgrades:** bigger troupe, star performers, touring to more planets, salon services.
- **Tier milestones:** shows performed, cities toured, audience size, an opening night (challenge).
- **Events:** opening night, a star performer quits or is poached, a famous review on the HoloNet.
- **Ties into:** Entertainer professions, Tailor (costumes), Cantina, player city growth.

### 7. Medical Clinic
- **HQ:** city medical center, house.
- **Links:** vendors (medicine), crafting stations.
- **Staff:** doctors, medics, a pharmacist.
- **What it does:** sells buff packages, heals wounds, stocks stimpacks and medicine (made by your Manufacturing or
  bought in); supplies medicine to your Mercenary Company and guilds.
- **Earns from:** treatments and buffs for bots and players, medical supply contracts.
- **Costs:** wages, medical supplies, licence.
- **Upgrades:** better buff packages, more doctors, field hospital (supports guild contracts), emergency ward.
- **Tier milestones:** patients treated, buffs sold, supply contracts filled, an outbreak response (challenge).
- **Events:** an outbreak on the planet (demand spikes, a mission to deliver medicine), a GCW battle nearby (wounded
  pour in).
- **Ties into:** Doctor/Medic, Bio-Engineer, Mercenary Company and guilds, world events.

### 8. Space Trading Company (freight, trade routes, space smuggling)
Replaces the earlier "Shipping Company" and takes over trade routes from the Trading House.
- **HQ:** a house or guild hall near a starport or shuttleport; city shuttleport/garage.
- **Links:** your ships; vendors at destinations; landing pads (if added).
- **Staff:** pilots (bots or companions), cargo masters, gunners, escorts.
- **What it does:** freighters fly real routes in space (JTL) between planets and space stations. Three kinds of work:
  - **Freight:** hauls goods for your other businesses and for contracts.
  - **Trade runs:** buys goods cheaply where they're plentiful and sells where they're scarce; prices differ by
    planet and shift with events.
  - **Smuggling runs** (needs the Smugglers' Guild, combined or allied): contraband in hidden holds. Far more profit,
    plus Imperial inspections and blockades.
  You can fly any run yourself or as an escort, for a better result.
- **Earns from:** freight contracts, trade-run profit, smuggling contracts, delivery fees from your other businesses.
- **Costs:** wages, ship upkeep, fuel/hyperspace fees, cargo insurance, docking fees, bribes (smuggling).
- **Upgrades:** more freighters, bigger holds, armed escorts, more routes, hidden compartments, insurance.
- **Tier milestones:** cargo delivered, routes opened, trade profit made, a pirate ambush beaten (challenge), running
  a blockade (challenge).
- **Events:** pirate ambush on a route (defend it in space), Imperial inspection, a rush delivery, a price crash on a
  route.
- **Ties into:** JTL (goal 1), Trading House, Mining, Smugglers' Guild, space events.

### 9. Mercenary Company (guild)
- **HQ:** guild hall, house, a remote outpost.
- **Links:** none required; a barracks building (house) adds roster space.
- **Staff / members:** hired fighters (bots), companions, a quartermaster, a medic. Members rise in rank.
- **What it does:** takes **protection and combat contracts**: escort a caravan, guard another business or a city,
  clear a dungeon, fight for a faction in the GCW, help a world boss attempt. The crew's strength decides success; you
  can join any contract and lead it yourself for a better result.
- **Earns from:** contract pay, faction pay, loot share.
- **Costs:** wages, gear (from your Manufacturing), medicine (from your Clinic), losses on failed contracts.
- **Upgrades:** bigger roster, veteran ranks, better gear, a reputation that opens harder contracts.
- **Tier milestones:** contracts completed, contract difficulty reached, members at veteran rank, leading a hard
  contract in person (challenge).
- **Events:** a contract goes wrong (rescue mission), a rival company competes for the same job, a faction offers a
  long contract.
- **Ties into:** combat professions, companions (goal 2), faction reputation, events and world bosses.

### 10. Bounty Hunters' Guild (guild)
- **HQ:** guild hall, house; a cantina back room works well (combine-able with a Cantina).
- **Links:** mission terminals (as the guild's own bounty board), houses as safehouses.
- **Staff / members:** hunters (bots, companions), trackers and investigators (droids, slicers).
- **What it does:** takes **bounties** from the guild's own board: named NPC targets that move around the galaxy,
  bot "players" with prices on their heads, Hutt and faction warrants. Investigators find the target's trail;
  hunters bring them in. Big bounties are missions you hunt in person.
- **Earns from:** bounty payments (more for "alive"), Hutt and faction warrants.
- **Costs:** wages, tracking droids and probes, informants (a sink), losses on failed hunts.
- **Upgrades:** better trackers, more hunters, informant networks on more planets, high-value warrants.
- **Tier milestones:** bounties collected, target difficulty reached, "alive" captures, a famous target (challenge).
- **Events:** a target hires protection, a target escapes and becomes a recurring rival, a rival guild takes the same
  bounty, a bounty is placed on *you*.
- **Ties into:** Bounty Hunter profession, recurring rivals, Living World bots, Smugglers' Guild (they're often the
  targets), faction and Hutt reputation.

### 11. Hunters' Guild (guild)
- **HQ:** guild hall, a house; a remote outpost or lodge.
- **Links:** none required; camps as field bases.
- **Staff / members:** hunters, scouts, trappers, skinners.
- **What it does:** takes **creature contracts**: cull a lair that threatens a city or a harvester, hunt a rare or
  legendary creature, supply meat, hides, bone and milk in bulk, capture live animals. Trophy hunts for the rarest
  beasts are challenges you do in person.
- **Earns from:** cull bounties from cities and businesses, creature resources sold to your businesses and the
  bazaar, trophy sales, live captures sold to the Creature Ranch.
- **Costs:** wages, gear, camp kits, travel.
- **Upgrades:** more hunters, better scouting (find lairs and rare creatures), bigger hauls, trophy hall in the HQ.
- **Tier milestones:** creatures culled, resources supplied, rare creatures taken, a legendary hunt (challenge).
- **Events:** a lair grows into an infestation near a city, a rare creature is sighted, a hunter is lost in the wild
  (rescue).
- **Ties into:** Scout, Ranger, Creature Handler, Bio-Engineer, Chef and Tailor (creature resources), Creature Ranch,
  trophy decor.

### 12. Smugglers' Guild (guild, underworld)
Replaces the earlier "Smuggling Ring".
- **HQ:** a house in Hutt territory (e.g. Tatooine, Lok), a hidden outpost, a cantina back room. Needs Hutt
  reputation to found.
- **Links:** hidden stashes (houses), and a Space Trading Company for runs in space.
- **Staff / members:** smugglers, slicers, a fixer, runners.
- **What it does:** runs **contraband** (spice, weapons, stolen goods) for Hutt and Black Sun contracts on the
  ground and, with a Space Trading Company, in space. Fences stolen goods. Each run builds **heat**: too much heat
  brings Imperial inspections, raids on the HQ, or bounty hunters (possibly a rival Bounty Hunters' Guild).
- **Earns from:** contraband contracts (high), black-market sales, fencing.
- **Costs:** bribes (a sink), wages, lost cargo, fines when caught.
- **Upgrades:** better slicers (lower heat), hidden compartments, contacts in the Empire, more routes, a black-market
  vendor in the HQ.
- **Tier milestones:** runs completed, heat kept low, Hutt reputation reached, a big Hutt job (challenge, becomes a
  heist).
- **Events:** Imperial raid (fight or flee), a double-cross, a big Hutt job, a bounty on the guild's leader.
- **Ties into:** Smuggler profession, heists, Hutt/Black Sun reputation, Space Trading Company, GCW, Bounty Hunters.

### 13. Creature Ranch
- **HQ:** a house with land nearby; a remote outpost.
- **Links:** none required; houses as barns add capacity.
- **Staff:** handlers, trainers, a bio-engineer.
- **What it does:** breeds and trains pets and mounts; sells them; supplies creatures for fighting pits and races.
- **Earns from:** pet and mount sales, race and pit winnings, stud fees.
- **Costs:** wages, feed (from food Manufacturing), vet care (Clinic).
- **Upgrades:** more pens, better trainers, rare breeds, race-ready stock.
- **Tier milestones:** creatures raised, creatures sold, races won, a champion bred (challenge).
- **Events:** a creature escapes (catch it), a champion is born, a race day.
- **Ties into:** Creature Handler, Bio-Engineer, Ranger, Hunters' Guild (live captures), gambling (races and pits).

### 14. Property Company (real estate)
- **HQ:** any house.
- **Links:** houses you own.
- **Staff:** a property manager, a decorator.
- **What it does:** rents your spare houses to Living World bots (they move in and live there); furnishes them with
  your furniture; attracts new residents to your city.
- **Earns from:** rent from bot tenants.
- **Costs:** structure maintenance, furnishing, city tax.
- **Upgrades:** more houses, better furnishing (higher rent), "landmark" homes that raise city rank.
- **Tier milestones:** houses rented, tenants kept, city population added, a landmark home built (challenge).
- **Events:** a bad tenant, a famous resident moves in, a housing rush when the city ranks up.
- **Ties into:** Architect, player cities (population and rank), Living World (bots need homes).

### 15. Farm (owner, 2026-12-17: "with the creature ranch we should have a farm as well")
- **HQ:** a barn, a house or a merchant tent (a farm stand).
- **Links:** a Resource Depot (where the harvest goes); sells to a Cantina (food) and a Creature Ranch (feed).
- **Staff:** farmhands.
- **What it does:** grows the crops that spawn on its HQ's planet (grain, vegetables, fruit, fungi) and puts the
  harvest in its Resource Depot as real resources; sells produce at market.
- **Earns from:** market buyers; supply sales to linked businesses (Cantina, Creature Ranch).
- **Costs:** upkeep, farmhand wages.
- **Upgrades:** the shared tracks (Efficiency, Capacity: more harvest and buyers, Prestige).
- **Tier milestones:** market buyers, units produced, credits earned.
- **Events (later):** a bumper crop, a blight, a harvest fair.
- **Ties into:** Chef and food crafting (real crops in the depot), Creature Ranch (feed), Cantina (kitchen), Mining
  (the same depot).

### What v1 of each type does (2026-12-17, business types v4)
All ten types after section 2 run on the simulated-customer model the Cantina, Troupe and Clinic use (customers an
hour x spend, a daily cap, weekly upkeep; numbers in `business_types.lua`, `customers` names them in game). The Farm,
the Creature Ranch and the Hunters' Guild also **produce real resources** into a linked Resource Depot every pass
(`produce` classes from the HQ planet's current spawns, `unitsPerHour` by tier). Everything in the sections above
that isn't in that sentence (events, specializations, risk for smugglers, real ships and contracts, bot tenants) is
later work; see `BUSINESS-V4.md`.

---

## Supply chains (why it's deeper than separate businesses)

Your businesses can buy from and sell to each other, and the terminal shows the whole chain:

- **Mining → Manufacturing → Trading House / Space Trading**: resources become goods, goods go to shops on other planets.
- **Food Manufacturing → Cantina → Casino**: drinks feed the cantina; the cantina's crowd feeds the casino.
- **Manufacturing + Clinic → Mercenary Company and guilds**: gear and medicine keep your fighters alive and earning.
- **Smugglers' Guild ↔ Space Trading Company**: the same ships carry legal and illegal cargo, with very different risks.
- **Hunters' Guild → Manufacturing (food, clothing) / Creature Ranch / trophy decor**.
- **Creature Ranch → Casino / pits / races**: your animals bring the gamblers.
- **Bounty Hunters' Guild ↔ Smugglers' Guild**: one hunts the other; owning both is possible, but they don't trust
  each other (a fun source of events).
- **Property Company → city growth → more customers for everything else.**

A player who runs a few linked businesses earns more than one running many unconnected ones, which keeps it about
smart choices instead of owning everything.

## Suggested first version (v1)

Start with two types that use systems that already exist and need the fewest new pieces:
1. **Mining Company** (harvesters already exist).
2. **Cantina with Casino side** (cantinas, slots and roulette exist; entertainers and bots come from the Living World spike).
Then **Manufacturing** (factories exist) to make the first supply chain, then the guilds, starting with the
**Mercenary Company** (it builds on companions).

## Open questions for the owner

- How many businesses can one character own at once? (Suggest 3, more through a skill or city rank.)
- ~~Can friends co-own a business? Should guild businesses link to real player guilds?~~ Yes to both (owner,
  2026-12-06); see `BUSINESS-PROGRESSION.md` for ownership, landmarks, upgrades, bonuses and links.
- Should bot-owned businesses compete with yours (e.g. a rival cantina across the street, a rival hunters' guild)?
- Should a failing business be able to go bankrupt and close, or only lose money?
- Tier pacing: how long should tier V take? (Suggest weeks to months of regular play.)
