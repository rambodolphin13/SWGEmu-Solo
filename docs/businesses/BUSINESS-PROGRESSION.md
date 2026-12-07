# Businesses: Ownership, Upgrades, Bonuses and Links

Status: **draft for owner review** (2026-12-06). Goal 5 in `GOALS.md`. Companion to `BUSINESS-TYPES.md`
(what each business does). This doc covers **who owns a business, how it grows, what it gives you, and how
businesses work together**.

Numbers are placeholders to be tuned. Nothing here is approved for building yet.

---

## 1. Ownership

Three ways to own a business (owner, 2026-12-06: co-owning and guild ownership are wanted).

| | Sole owner | Co-owned | Guild-owned |
|---|---|---|---|
| Who owns it | one character | 2–5 partners | a player guild |
| Who decides | the owner | by role (below) | guild leader and officers, by guild rank |
| Where profit goes | owner | split by shares | the business treasury; payouts to members by rank or share |
| Counts toward a character's business limit | yes | yes, for each partner | no (counts toward the guild's limit instead) |

- **Business treasury.** Every business has its own account. Income goes in; wages, upkeep and upgrades come out.
  Owners withdraw profit from it (sole), or it pays out on a schedule (co-owned and guild).
- **Roles** (co-owned and guild-owned):
  - **Owner / guild leader**: everything, including selling, closing, adding partners.
  - **Partner / officer**: spend from the treasury up to a limit, buy upgrades, hire staff, manage links.
  - **Manager**: run day-to-day (stock, prices, staff), no spending on upgrades. A companion can be a manager.
  - **Staff**: work there; no control. (Bots, companions, or other players.)
- **Shares** (co-owned): set when a partner joins (by what they put in). Profit splits by share. A partner can sell
  their share to another partner, or the others can buy them out.
- **Guild-owned**: founded with credits from guild members into the treasury. Guild rank sets each member's role.
  A guild can own more businesses as it grows (e.g. 1 + 1 per 10 members, or by guild level if we add one).
  Members get the business's **member perks** (section 4) wherever they are.
- **Changing ownership**: sole → co-owned (invite partners), sole/co-owned → guild-owned (sell or donate to a guild),
  and back. Tier, upgrades and reputation stay with the business.
- **Selling**: to another player, a guild, or back to the NPC market (for a fraction of what was spent: a sink).

## 2. Landmark businesses (buy existing businesses in NPC cities)

Owner, 2026-12-06: wanted. Famous places already in the game can be bought, and they come with special bonuses.

- **What they are:** a business in an existing building of a stock NPC city, such as a city's main cantina, a
  starport trading post, a hotel, a theater, a medical center or a shipyard office. The building stays as it is (no
  remodelling); the NPC staff stay too, and now work for you.
- **Examples** (to research for each city):
  - Mos Eisley's cantina (Tatooine): Cantina + Casino; Hutt contacts, smugglers and bounty hunters as customers.
  - Mos Espa cantina (Tatooine): Cantina + Casino; podrace betting.
  - Theed's cantina or hotel (Naboo): wealthy customers, higher prices.
  - Coronet's hotel or cantina (Corellia): trade and spacer customers.
  - Starport trading posts: Trading House with high foot traffic.
  - Starport hangars: Space Trading Company with a docking-fee discount.
  - City medical centers: Medical Clinic with steady patients.
- **One owner per landmark** on the server (a single player, partners, or a guild).
- **How you get one** (they're end-game goals, not starter businesses):
  1. Own a business of the same type at **tier III or higher**.
  2. Have **reputation** with the city or faction that controls it (e.g. the Hutts for Mos Eisley).
  3. Pay a large **buy-in** (a big sink) to the current NPC owner.
  4. Complete a **takeover challenge**, a short quest line (win the owner's trust, settle a debt, deal with a rival).
- **What makes them special:**
  - **High base traffic**: many more customers than a player-built business of the same tier.
  - **A unique perk** for each landmark (e.g. Mos Eisley: access to special Hutt contracts; Theed: noble clients who
    pay more; a starport post: imports from off-world).
  - **Network hub**: a landmark strengthens the links of every business connected to it (section 5).
  - **Prestige**: a title for the owner(s), HoloNet coverage, and a plaque in the building.
- **Keeping it:** landmarks have higher upkeep and draw rivals. A bot rival may try to buy it out, or a crime boss
  may lean on you; these become events. A landmark that falls into deep debt goes back to its NPC owner (open
  question: or only loses its perk until paid).

---

## 3. Upgrades

A business grows in three layers. Each layer opens up the next.

### Layer 1: Tier (I–V), earned
From `BUSINESS-TYPES.md`: each tier needs **milestones** hit at the current tier, plus credits and crafted parts,
and at tiers IV–V a related skill or rank. A tier raises base limits and sets the **maximum level of every
upgrade track** (a tier III business can have tracks up to level 3).

### Layer 2: Upgrade tracks, bought
Every business has the same five **general tracks**, plus two or three **type tracks**. Track levels 1–5 are bought
with credits plus crafted parts or resources. **Track level can't exceed tier.**

General tracks (all types):

| Track | Each level gives |
|---|---|
| **Capacity** | more linked structures, staff slots and warehouse space |
| **Efficiency** | lower upkeep and wages, less waste, faster work |
| **Reach** | more planets, routes, customers or contract boards |
| **Security** | better defence against raids, theft, inspections and bad events |
| **Prestige** | faster reputation gain, HoloNet coverage, better staff applicants |

Type tracks (examples; each type in `BUSINESS-TYPES.md` gets its own):

| Business | Type tracks |
|---|---|
| Mining Company | Survey (better spawn reports), Extraction (harvester output), Logistics (haulage) |
| Manufacturing | Production Lines (second line, then third), Quality Control (closer to schematic ceiling), Branding |
| Trading House | Storefront (foot traffic), Pricing (smarter auto-pricing), Branches (shops in other cities) |
| Cantina + Casino | Stage (entertainers), Bar (menu, prices), Tables (more and bigger games), VIP Room |
| Space Trading | Fleet (more freighters), Holds (cargo, hidden holds), Escorts, Routes |
| Mercenary Company | Roster, Training (member ranks), Armoury |
| Bounty Hunters' Guild | Trackers, Informants, Warrants (higher-value targets) |
| Hunters' Guild | Scouting, Field Camps, Trophy Hall |
| Smugglers' Guild | Slicers (lower heat), Contacts (bribes cost less), Black Market |
| Medical Clinic | Wards, Buff Packages, Field Hospital |
| Entertainment Troupe | Performers, Touring, Salon |
| Creature Ranch | Pens, Training, Breeding |
| Property Company | Portfolio (more houses), Furnishing, Landmark Homes |

Upgrades take **build time** (from an hour at level 1 to a day or two at level 5) so they feel like real work, and
the business keeps running meanwhile.

### Layer 3: Specializations, chosen
At **tier III**, pick one of two **specializations**; at **tier V**, unlock its **mastery**. You can respecialize for
a cost (and lose the mastery until earned again). Examples:

| Business | Specialization A | Specialization B |
|---|---|---|
| Mining Company | Deep Core (higher output on minerals and chemicals) | Prospectors (find and claim rare spawns first) |
| Manufacturing | Mass Production (speed, volume) | Artisan Workshop (quality, named items) |
| Trading House | Discount Chain (volume, many shops) | Luxury Boutique (few items, high prices, rich customers) |
| Cantina + Casino | Music Hall (entertainment, buffs) | Gambling Den (tables, high rollers) |
| Space Trading | Bulk Freight (big, safe, steady) | Fast Runners (small, quick, high-value and smuggling) |
| Mercenary Company | Shock Troops (combat, GCW) | Bodyguards (escort, protection) |
| Bounty Hunters' Guild | Trackers (find anyone, anywhere) | Enforcers (dangerous targets, alive captures) |
| Hunters' Guild | Big Game (legendary creatures, trophies) | Provisioners (bulk resources, culling contracts) |
| Smugglers' Guild | Spice Runners (high-profit contraband) | Fences (black market, stolen goods) |
| Medical Clinic | Field Medicine (supports guild contracts) | Spa and Buff Parlour (buffs for patrons) |
| Entertainment Troupe | Touring Company | Resident Theater |
| Creature Ranch | Mounts and Pets | Racing and Fighting Stock |
| Property Company | Housing Estates (many tenants) | Prestige Homes (few, high rent, city rank) |

---

## 4. Bonuses

Bonuses come from tier, tracks, specialization, links (section 5) and landmarks. They fall into three groups.

### Business bonuses (make the business better)
More output, income, customers, contract quality, lower costs, better resistance to bad events. Most bonuses are here.

### Owner and member perks (help the people who own it)
Given to sole owners, partners, and guild members of a guild-owned business. Examples by type:
- **Discounts** at your own businesses (and linked ones): cheaper buffs at your clinic, drinks at your cantina,
  docking fees at your starport.
- **Access**: a contract board, black-market vendor, special trade route or bounty list only owners can use.
- **Services**: free storage in the warehouse, your goods hauled for you, your harvesters maintained.
- **Convenience**: travel to your HQ at a discount, a business terminal you can reach from any of your businesses.
- **Prestige**: titles (e.g. "Proprietor of ...", "Guildmaster of ..."), HoloNet mentions, trophy and plaque decor.

### Small personal combat/crafting bonuses (kept modest)
A few perks may touch your character directly (e.g. a slightly longer entertainer buff at your own cantina, a small
crafting-time cut at your own factory). **Rule:** these stay small and never replace professions, so they don't
undo the class balance (goal 13). Each one is listed in the goal 13 baseline doc once it exists.

### How bonuses scale
- Bonuses grow with tier and track level.
- Specializations swap *what* you're good at, not *how much*: A and B are worth about the same.
- **Stacking cap**: total bonus to any single stat from all sources (tracks, links, landmarks) has a cap (e.g. +50%),
  so owning everything doesn't break the economy.

---

## 5. Links between businesses

Owner, 2026-12-06: businesses that share an owner, a co-owner or a guild can be linked for bonuses, and some features
need a link to work.

### Who can link
- **Related businesses** link freely: the same owner, a shared partner, or the same guild. Full link bonuses.
- **Alliances**: unrelated owners can sign an alliance contract (a fee each period, cancel any time). Alliance links
  give **half** the bonus and can't unlock *required* features unless the alliance is at tier III+ on both sides.
- **Landmark hubs**: a landmark business strengthens every link it's part of (+25% to that link's bonus, placeholder).
- **Limits**: each business has a number of link slots (2, +1 at tiers III and V). A link has a level equal to the
  **lower tier** of the two businesses.

### What a link does
1. **Supply at cost**: goods move between the two without fees or markup (internal transfers, not new credits).
2. **Synergy bonus**: each natural pair has its own bonus (table below), scaled by link level.
3. **Unlocks**: some features **require** a link to a business of a given type and tier.

### Link table (examples)

| Link | Synergy bonus | Requires the link |
|---|---|---|
| Mining → Manufacturing | less waste, resources delivered automatically | auto-supply of factories |
| Manufacturing → Trading House | auto-restock, "brand" reputation boost | branded goods on vendors |
| Manufacturing (food) → Cantina | drinks at cost, more patrons | the cantina's premium menu |
| Cantina ↔ Casino (combined) | patrons gamble, winners drink | VIP room (high-stakes tables) |
| Entertainment Troupe → Cantina / Casino | star nights, bigger crowds | headline shows |
| Creature Ranch → Casino | betting draws crowds | creature races and fighting pits at the casino |
| Hunters' Guild → Creature Ranch | live captures | rare breeds (Hunters' Guild tier III+) |
| Hunters' Guild → Manufacturing | creature resources at cost | trophy decor and exotic leathers |
| Medical Clinic → Mercenary Company / guilds | fewer losses on contracts | field hospital, hard contracts (tier IV+) |
| Manufacturing (weapons/armour) → Mercenary / guilds | better gear, cheaper | armoury track above level 3 |
| Mining → Space Trading | bulk freight contracts | off-world resource exports |
| Trading House → Space Trading | imports and exports | trade runs to space stations |
| Smugglers' Guild → Space Trading | hidden holds | **smuggling runs** in space |
| Smugglers' Guild → Cantina | back-room deals, contraband buyers | black-market vendor in the cantina |
| Bounty Hunters' Guild → Cantina | warrants posted in the bar, informants | "word on the street" leads |
| Mercenary ↔ Bounty Hunters' Guild | joint operations | high-value armed targets |
| Property Company → any business in the same city | more local customers (residents) | — |

### Conflicts (for fun)
Some pairs don't trust each other. Owning both is allowed, but they trigger events:
- **Smugglers' Guild + Bounty Hunters' Guild**: a bounty lands on one of your own smugglers (take it, bury it, or
  warn them).
- **Smugglers' Guild + Mercenary Company working for the Empire**: an informant problem.
- **Two of your businesses chasing the same contract**: you choose which one gets it.

### Networks
All the businesses linked together form a **network**, shown on the business terminal as a map (who supplies whom,
what bonus each link gives, which features each link unlocks). Guild-owned networks show for every member.
Network-wide bonuses (e.g. "five linked businesses: +5% reputation gain for all") are a possible later addition,
still under the stacking cap.

---

## 6. Goods, resources and loot

Owner, 2026-12-06: businesses produce **items and resources for the owner**, not only credits.

### How output works
- **Hauls.** Each business produces hauls on its schedule (per contract, per run, per production cycle). A haul can
  hold credits, resources, items and loot. You get a mail with what came in.
- **Where it goes.** Each business has **routing rules** you set per kind of goods:
  - **Owner's crate**: items held in the HQ for you to collect (or a partner/guild member by role).
  - **Warehouse**: kept as business stock (used for upgrades, contracts, supplying linked businesses).
  - **Hall vendor**: put up for sale at the business's own vendor (see below).
  - **Linked business**: sent along a link (e.g. hides from the Hunters' Guild to your clothing factory).
  - **Sell to NPC buyer**: turned into credits for the treasury at a low price (a floor, so nothing gets stuck).
- **Hall vendor.** Every HQ can have a business vendor that sells its own output, priced by rules (cost +%, match the
  bazaar, clearance). The Bounty Hall sells confiscated gear, the Hunters' Lodge sells trophies and hides, the
  Smugglers' den sells black-market goods. Bots shop there too. A link to a Trading House improves pricing and traffic.
- **Shared ownership.** Co-owned and guild-owned businesses choose how hauls are split: into the warehouse (default),
  by shares, by rank, or in turns. Rare items can be set to "hold for owner/leader to assign".
- **Going in person pays.** When you (or companions) take part in a contract or run, the haul is bigger and rare drops
  are more likely, so playing beats waiting.
- **Quality and rarity scale with** tier, contract difficulty, specialization and the business's staff. Loot comes
  from the game's **real loot tables** (Core3 loot groups) at the **same quality as your own loot** (owner,
  2026-12-06); going in person adds quantity and rare-drop chance, not a quality jump.

### What each business produces

| Business | Credits | Resources | Items and loot | Rare finds |
|---|---|---|---|---|
| Mining Company | contracts | harvested resources | survey reports (sellable) | first claim on rare spawns, high-quality samples |
| Manufacturing | orders, sales | leftovers from runs | crafted goods, factory crates | "masterwork" runs at your schematic ceiling |
| Trading House | sales | — | goods bought in from bots | off-world curios and decor |
| Cantina + Casino | sales, house edge | — | drinks and food, card packs (goal 17), casino tokens | items lost or wagered by bot high rollers (decor, deeds, rare clothing) |
| Entertainment Troupe | tickets, bookings | — | fan gifts, holo posters | gifts from wealthy admirers, rare costume pieces |
| Medical Clinic | treatments | — | medicines, stims, buff items | creature/patient samples for Bio-Engineers |
| Space Trading | freight, trade | goods from trade runs | ship components salvaged from pirates, cargo crates | rare off-world goods, salvaged ship parts |
| Mercenary Company | contract pay | — | loot share from contracts (weapons, armour), faction items | named-enemy gear, faction rewards from GCW contracts |
| Bounty Hunters' Guild | bounty pay | — | **the target's gear** (weapons, armour, clothing), confiscated goods | named-target signature weapons and armour, a trophy holo of each famous target |
| Hunters' Guild | cull bounties | **meat, hide, bone, milk** | **creature loot drops** (the creature's normal loot table) | trophies and mounted heads (decor), rare pearls and gems, creature DNA, live captures |
| Smugglers' Guild | contraband pay | — | contraband (spice and other usable items), stolen goods, slicing tools | black-market items not sold anywhere else |
| Creature Ranch | sales, winnings | milk, eggs, hide, bone | pets and mounts | champion stock, rare-breed DNA |
| Property Company | rent | — | furniture and decor tenants leave behind | "estate sale" rarities |

### More ideas around output (suggested)
- **Business-only items.** Some items can only come from businesses: named-target gear from bounties, trophy mounts
  from legendary hunts, landmark-exclusive decor, high-roller rewards. That gives each business a reason to exist
  beyond credits.
- **Recycling.** A Manufacturing Works (or a Trading House upgrade) can break down unwanted loot into resources and
  parts. That clears out junk (an item sink) and feeds crafting.
- **Rare schematics and recipes.** Hard guild contracts can drop loot schematics, as pre-CU loot already does.
- **Upgrade materials.** Some upgrade costs need goods only a linked business makes (e.g. Hunters' Guild hides for
  the Field Camps track), which makes links matter.
- **Collections.** Sets of business items (all trophy heads from one planet, every famous bounty's holo) complete
  collections for badges and titles.
- **Display.** Trophies, holos of famous bounties and landmark plaques can be placed as decor in the HQ, raising its
  prestige.
- **Contract rewards you choose.** For big contracts, pick your reward: more credits, or an item from a short list.

---

## 7. Accounting notes (goal 16)

- Internal transfers along links (supply at cost) are **transfers**, never new credits.
- Payouts from a co-owned or guild treasury are transfers.
- Landmark buy-ins, upgrade costs, alliance fees, specialization respecs and selling back to the NPC market are
  **sinks**.
- Link bonuses never create credits directly; they improve output or cut costs, which is tracked by each business.
- **Items and resources** made by businesses are **item sources** and are logged the same way: what was created, by
  which business, from which haul. Each business has a cap per period, rare drops have their own limits, and a
  haul is only paid once (no duplicates after a crash or restart, goal 10).
- Recycling and selling to the NPC buyer are **item sinks**.

## 8. More ideas (owner likes all of these, 2026-12-06)

Loans and investing are fleshed out in `docs/banking/BANKING-AND-INVESTING.md`.

- **Staff with names and personalities.** Staff are characters: a name, a few traits (honest, greedy, talented,
  lazy), a skill level that rises with work, and loyalty. Good staff can be poached by rivals; bad ones can steal.
  Many staff are Living World bots you've met. You can train staff in a skill you have yourself.
- **Daily business tasks.** A short list of quick jobs per business each day (a delivery, a complaint, a supplier
  dispute, an inspection) worth a bonus and milestone progress, so there's always something small to do.
- **Rival businesses.** Bot-owned businesses compete for the same customers and contracts in each city: price wars,
  poached staff, sabotage, and hostile takeover attempts (both ways: you can buy them out).
- **Government and faction contracts.** Big orders from the Empire, the Rebellion, the Hutts or a city (armour for a
  garrison, medicine for a base, freight for a fleet). Supplying a side raises your standing with it and lowers it
  with the other, and can tip the GCW in that area.
- **Loans.** Start-up capital from a bank or the Hutts. Bank loans are safe and slow; Hutt loans are fast, and if you
  fall behind, enforcers come calling (an event). Interest is a credit sink.
- **Branches.** Any business type (not only the Trading House) can open branches in other cities at higher tiers;
  each branch is a smaller location tied to the main HQ.
- **Your brand.** Business name, sign, logo banner, staff uniforms (made by a Tailor), décor style. Prestige rises
  with a good look; branded items carry the name.
- **Galactic business awards.** A yearly (or seasonal) event ranking businesses by type: winners get a trophy, a
  title, HoloNet coverage and a prestige boost.
- **Investing in NPC companies** *(big bet)*: buy shares in in-game companies (shipbuilders, mining and droid
  makers); their value moves with world events and the GCW. A credit sink with a chance of profit.
- **Business datapad.** A device that lets owners check reports, set routing rules and approve upgrades from anywhere.

## 9. Open questions for the owner

- How many partners can co-own one business? (Suggest up to 5.)
- How many businesses can a guild own? (Suggest 1 + 1 per 10 members, or by guild level.)
- Landmarks: should one go back to its NPC owner after deep debt, or only lose its perk until paid?
- Should bots be able to own landmarks first (so you have to take them from a bot)?
- Alliance links between unrelated players: worth having, or keep links to related businesses only?
- ~~Business loot: as good as what you'd get yourself?~~ Yes (owner, 2026-12-06): the same quality as your own
  loot. Going in person still gives bigger hauls and better odds on rare drops.
