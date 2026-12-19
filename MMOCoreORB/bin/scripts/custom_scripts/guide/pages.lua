-- Solo: the Galactic Guide's pages (GOALS.md goal 20, spec docs/guide/GUIDE-SPEC.md).
--
-- The only file a writer touches. When you change a custom system, update its page here in the same commit.
-- Each page states only what is live on the server: a planned system gets no page.
--
-- Fields:
--   id        internal name (used by tests and logs)
--   title     the row in the topic list
--   text      the page (keep it under about 1,500 characters; "\n" starts a new line)
--   sources   the files and docs the page was written from, so a writer knows what to reread
--   waypoints optional places; the guide offers the nearest one on the player's planet (or the first one).
--             Either { planet, x, y, label } or { planet, cell, label } (the building that holds that cell).
--   waypointSource optional name of a list the guide builds at runtime ("buffers": the cantina buffers)
--
-- The server reads this file at start; a change needs a restart (no rebuild).

GalacticGuidePages = {
	{
		id = "welcome",
		title = "Welcome: what is different here",
		sources = { "GOALS.md (Vision)" },
		text = "This galaxy is set up for one player, or a few friends, with pre-CU rules.\n\n"
			.. "- Your other characters on this account travel with you as companions.\n"
			.. "- The Jawa market outside the Mos Eisley starport sells deeds, gear, vehicles, ships and decor.\n"
			.. "- Dancer and musician buffers work in the cantinas.\n"
			.. "- You can found a business (a cantina, a farm, a smugglers' guild and more), store resources in a "
			.. "Resource Depot and open a better bank account.\n"
			.. "- Starfighters can fly over planets as well as in space.\n\n"
			.. "Pick a topic for the details. Most pages can put a waypoint in your datapad.",
	},
	{
		id = "companions",
		title = "Companions (your other characters)",
		sources = { "docs/companions/COMPANION-WINDOW.md", "src/server/zone/managers/companion/AccountCompanionManager.cpp" },
		text = "Every other character on your account is a companion. Each one has a control device in your datapad.\n\n"
			.. "Call: use the device to bring the companion out. It joins your group, fights beside you, heals, "
			.. "follows you on travel and comes back after you use a shuttle.\n"
			.. "All companions: on any companion device's menu, opens one window for all of them (call, store, "
			.. "tasks, behavior, gear, abilities). /companion does the same if your client has the command.\n"
			.. "Behavior: fighting style, looting your kills, gathering (harvesting corpses and sampling beside you).\n"
			.. "Gear and inventory: dress and arm the companion from your inventory.\n"
			.. "Send on a task: from the ground, send a companion hunting, or surveying if it has the skill. While "
			.. "away it can't be called or played; what it brings back goes to its own inventory.\n"
			.. "Crafting: a companion out with you adds a quarter of its own assembly and experimentation skill.\n"
			.. "Space: companions come aboard when you launch and man the turrets; a pilot companion flies as your "
			.. "wingman in its own ship.",
	},
	{
		id = "jawa_market",
		title = "The Jawa market (vendors)",
		sources = { "custom_scripts/screenplays/jawa_market_spawner.lua", "custom_scripts/screenplays/*_vendor.lua" },
		text = "A row of Jawa traders stands outside the Mos Eisley starport. Talk to each one to browse.\n\n"
			.. "Structure Dealer: house, factory and harvester deeds, Business Licenses and Resource Depots.\n"
			.. "Weapon & Armor Dealer: weapons, armour, clothing and accessories, including many NGE-era designs.\n"
			.. "Vehicle Dealer: speeders, bikes, walkers and novelty vehicles.\n"
			.. "Starship Dealer: ship deeds (including NGE-era fighters), ship components, repair and customization kits.\n"
			.. "Droid Dealer, Crafting Supplier, Supply Dealer, Furniture Dealer and Veteran Dealer.\n"
			-- ships with nge_collections3 + nge_collections4 (Claude 2026-12-13): remove if they are not installed
			.. "The Furniture Dealer also has NGE-era decor: Aurebesh letter tiles, hanging lamps, posed IG-88 and "
			.. "stormtrooper statues and creature figures.\n"
			.. "Jawa Black Market Dealer: rare goods; its stock changes.\n"
			.. "Jawa Buyer: buys almost anything you carry (cheaply). Resource crates pay 1 credit per unit.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Jawa market (Galactic Guide)" },
		},
	},
	{
		id = "buffers",
		title = "Buffers in the cantinas",
		sources = { "custom_scripts/screenplays/events/dancer_buffer_spawns.lua", "custom_scripts/mobile/conversations/dancer_buffer_conv.lua" },
		text = "A dancer and a musician perform in the main cantinas of Tatooine, Naboo, Corellia and Talus. "
			.. "Talk to either one and pay for a buff package:\n\n"
			.. "Basic: 2,000 credits, +750 health, action and mind for 2 hours.\n"
			.. "Enhanced: 7,500 credits, +1,500 to all three for 4 hours.\n"
			.. "Premium: 25,000 credits, +3,000 to all three for 8 hours and 25% run speed for 2 hours.\n\n"
			.. "Each package also heals your wounds and battle fatigue. You can ask them to change the dance or song.",
		waypointSource = "buffers",
	},
	{
		id = "living_world",
		title = "Living World",
		sources = { "docs/living-world/PLAYER-BOTS-SPEC.md", "custom_scripts/living_world/config.lua" },
		text = "The scheduled residents have left the Mos Eisley cantina and starport. "
			.. "You can still visit the cantina for dancer and musician buffs.",
		waypoints = {
			{ planet = "tatooine", cell = 1082877, label = "Mos Eisley cantina (Galactic Guide)" },
		},
	},
	{
		id = "starships",
		title = "Starships and flying over planets",
		sources = { "GOALS.md goal 1", "docs/jtl/ATMOSPHERIC-FLIGHT.md", "docs/jtl/JTL-GAPS.md" },
		text = "Jump to Lightspeed is on. To become a pilot, talk to a pilot recruiter: Sergeant Rhea in Coronet "
			.. "(CorSec), Dinge in Theed (RSF) or Kreezo in Tyrena (Havoc Squadron, Rebel). You get the novice "
			.. "pilot skill, a starter ship and your first patrol.\n\n"
			.. "Launch from a starport's space terminal. More ships, including NGE-era fighters such as the "
			.. "Naboo N-1, are sold by the Starship Dealer at the Jawa market.\n\n"
			.. "Flying over planets: outdoors and on foot, open your datapad and use Fly From Here on a "
			.. "starfighter. Use Land Here on the same ship to set down where you are. You need to be certified "
			.. "for the ship and have an engine installed. Not inside buildings, mounted or in combat. Ships "
			.. "you can walk around inside stay in space.\n\n"
			.. "Companions come aboard with you (see Companions).",
	},
	{
		id = "vehicles",
		title = "Vehicles",
		sources = { "GOALS.md goal 7", "custom_scripts/screenplays/vehicle_deed_vendor.lua", "DevKit/mods/nge_vehicles/README.md" },
		text = "The Vehicle Dealer at the Jawa market sells the classic speeders and bikes plus about thirty "
			.. "vehicles from later in SWG's life: BARC speeders, the Flare-S, skiffs, podracers, the T-47 "
			.. "snowspeeder, hover chairs and walkers (AT-PT, AT-XT).\n\n"
			.. "Use the deed to get the vehicle's control device in your datapad, then call it and mount up as usual.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Jawa market (Galactic Guide)" },
		},
	},
	{
		id = "businesses",
		title = "Businesses: how to start one",
		sources = { "docs/businesses/BUSINESS-V1.md", "docs/businesses/BUSINESS-V2.md", "docs/businesses/BUSINESS-V4.md", "custom_scripts/businesses/business_types.lua" },
		text = "You can turn a building you own into the headquarters of a business. It keeps its normal use.\n\n"
			.. "1. Buy a Business License from the Structure Dealer (Business Licenses, 25,000 credits).\n"
			.. "2. Stand inside a building you own and use the license. Pick a type that suits it and a name.\n"
			.. "3. Place the Business Terminal from your inventory in the HQ. Its Business menu keeps the books: "
			.. "treasury, tier, milestones, upgrades, staff, links and log.\n\n"
			.. "There are fifteen kinds. Mining Company and Manufacturing Works run your harvesters (through a "
			.. "Resource Depot) or your factories; no upkeep at tier I. Cantina and Casino, Entertainment Troupe "
			.. "and Medical Clinic earn from customers, even while you're away. The newer kinds have their own pages.\n\n"
			.. "Upkeep: each tier has a weekly upkeep, paid from the treasury as the server runs. If the treasury "
			.. "runs dry the rest is owed: no income and no tier up until a deposit pays it. While the server is "
			.. "down nothing is charged. When it starts again, a business catches up at most {catchUpHours} of earnings "
			.. "and pays upkeep for those hours; one that owes upkeep, or can't pay it, catches up nothing.\n\n"
			.. "Tiers I to V: when every milestone of your tier is met, Raise tier (the cost comes out of the "
			.. "treasury). Up to 3 businesses per character.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Structure Dealer (Galactic Guide)" },
		},
	},
	-- Business v4 pages (Claude 2026-12-18, SWG-132): the 10 types and shared features live since 2026-12-18 17:04.
	{
		id = "business_types",
		title = "Businesses: shops, guilds and traders",
		sources = { "docs/businesses/BUSINESS-V4.md (section 1)", "custom_scripts/businesses/business_types.lua" },
		text = "Seven kinds of business earn from customers who come and go on their own, even while you're away, "
			.. "up to a daily cap. At tier I:\n\n"
			.. "Trading House (merchant tent, house, guild hall or diner): about 5 shoppers an hour at 50 credits.\n"
			.. "Casino (cantina, guild hall, large house or diner): about 6 guests an hour. Every guest bets, and "
			.. "the house keeps a tenth of each bet.\n"
			.. "Property Company (house or guild hall): about 4 rents an hour at 60 credits.\n"
			.. "Mercenary Company (guild hall or large house): a contract every 2 hours at 500 credits.\n"
			.. "Bounty Hunters' Guild (guild hall or large house): a bounty every 3 hours at 750.\n"
			.. "Smugglers' Guild (guild hall, cantina or large house): a run every 4 hours at 1,000.\n"
			.. "Space Trading Company (garage, shuttleport, guild hall or large house): a cargo run every 5 hours "
			.. "at 1,250.\n\n"
			.. "Each tier up to V brings more customers and a higher cap. Upkeep starts at 8,000 a week, and the "
			.. "first tier up costs 60,000.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Structure Dealer (Galactic Guide)" },
		},
	},
	{
		id = "business_producers",
		title = "Businesses: farms, ranches and hunters",
		sources = { "docs/businesses/BUSINESS-V4.md (section 1)", "custom_scripts/businesses/business_types.lua" },
		text = "Three kinds of business put real resources into one of your Resource Depots every hour, on top of "
			.. "what their customers pay. At tier I:\n\n"
			.. "Farm (barn, house or merchant tent): about 200 units an hour of grain, vegetables, fruit and fungi. "
			.. "Market buyers pay 40 credits, about 4 an hour.\n"
			.. "Creature Ranch (barn, house or garage): about 150 units an hour of domestic meat, milk, eggs and "
			.. "wool. Livestock buyers pay 150, one or two an hour.\n"
			.. "Hunters' Guild (guild hall, house or barn): about 120 units an hour of wild meat, hide and bone. "
			.. "A hunt pays 200, about one an hour.\n\n"
			.. "First link a depot: Business > Link Resource Depot on the terminal. With no depot, or with upkeep "
			.. "owed, nothing grows. Each crop is one of the resources spawning on the HQ's planet right now, and "
			.. "the depot's log shows every delivery. Higher tiers grow up to five times as much.\n\n"
			.. "A Farm or Ranch can also feed your other businesses (see Businesses: links and supply chains).",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Structure Dealer (Galactic Guide)" },
		},
	},
	{
		id = "business_links",
		title = "Businesses: links and supply chains",
		sources = { "docs/businesses/BUSINESS-V4.md (section 2)", "custom_scripts/businesses/business_types.lua (BusinessLinks)" },
		text = "Businesses that suit each other do better together. On the terminal, Business > Link a business "
			.. "lists your other businesses that pair with this one and have a free slot. Yours means you own it, "
			.. "you share a partner, or it belongs to your guild.\n\n"
			.. "There are twenty pairs, such as a Cantina and Casino with a Casino, a Troupe with a cantina, a "
			.. "Clinic with a Mercenary Company, or a Trading House with a Space Trading Company. While both are "
			.. "open, both get a few percent more customers per level; the level is the lower of the two tiers. "
			.. "All links together add at most 25%. Slots: 2 at tier I, up to 4 at tier V.\n\n"
			.. "Supply chains: Farm to Cantina and Casino, Creature Ranch to Cantina and Casino, Farm to Creature "
			.. "Ranch, and Mining Company to Space Trading Company. Every hour the buyer buys matching resources "
			.. "from the supplier's Resource Depot and pays the supplier's treasury. The buyer's bonus counts only "
			.. "while deliveries arrive in full. This is how a Mining Company earns credits.\n\n"
			.. "Business > Business links shows every link and removes one.",
	},
	{
		id = "business_staff",
		title = "Businesses: staff",
		sources = { "docs/businesses/BUSINESS-V4.md (section 2, Staff)", "custom_scripts/businesses/business_types.lua (BusinessStaff)" },
		text = "Business > Staff on the terminal hires workers: bartenders, croupiers, shopkeepers, performers, "
			.. "nurses, farmhands, ranchers, trackers, guards and clerks. Each kind of business takes the roles "
			.. "that suit it.\n\n"
			.. "Places: 2 at tier I, up to 6 at tier V.\n"
			.. "Each worker brings a few percent more customers (all staff together at most 25%) and adds a "
			.. "wage of 1,200 to 1,800 credits a week to the upkeep.\n"
			.. "Workers stand around the Business Terminal while the business is open. They don't fight and "
			.. "can't be attacked. While the business is closed or its upkeep is owed, they stay home.\n\n"
			.. "Mining Companies and Manufacturing Works hire no one yet.",
	},
	{
		id = "business_partners",
		title = "Businesses: partners and guilds",
		sources = { "docs/businesses/BUSINESS-V4.md (section 2, Partners and guild ownership)" },
		text = "Run a business with friends.\n\n"
			.. "Partners: Business > Partners (owner only) adds up to 4 partners by first name, or removes them.\n"
			.. "Guild: Business > Make guild-owned (owner only) hands the running to your guild. Its leader, and "
			.. "members with the accept or kick right, act as officers; every member can see it and deposit.\n\n"
			.. "Who can do what:\n"
			.. "Owner: everything.\n"
			.. "Partners and guild officers: deposit, raise the tier, buy upgrades, hire staff, link businesses, "
			.. "depots and factories, and take landmarks.\n"
			.. "Guild members: see the overview and log, and deposit.\n"
			.. "Only the owner withdraws, renames, closes the business and chooses partners and the guild.\n\n"
			.. "Partners get no share of the profits, and the business doesn't count toward their own limit.",
	},
	{
		id = "business_cities",
		title = "Businesses: player cities",
		sources = { "docs/businesses/BUSINESS-V4.md (section 2, City tax and city growth)" },
		text = "A business whose headquarters stands in a player city pays the city 5% of what its customers spend. "
			.. "Every hour the tax moves from the business treasury to the city treasury. Supply sales between "
			.. "your own linked businesses aren't taxed.\n\n"
			.. "An open business also counts toward its city's size: 1 citizen at tier I, up to 5 at tier V. "
			.. "Here a city can already grow with its mayor alone, so those citizens make no difference yet.",
	},
	{
		id = "business_landmarks",
		title = "Businesses: landmarks",
		sources = { "docs/businesses/BUSINESS-V4.md (section 2, Landmarks)", "custom_scripts/businesses/business_types.lua (BusinessLandmarks)" },
		text = "Famous places in the old cities can be run by a business: Chalmun's Cantina and the Lucky Despot "
			.. "in Mos Eisley, the Mos Espa, Theed and Coronet cantinas, the Mos Eisley Starport and the Mos Eisley "
			.. "Theater. Only one business in the galaxy holds each.\n\n"
			.. "Business > Landmarks lists the ones your kind of business can take: the cantinas for a Cantina and "
			.. "Casino, the Lucky Despot for a casino, the starport for traders and smugglers, the theater for a "
			.. "troupe.\n"
			.. "You need tier III and a buy-in from the treasury of 1 to 1.5 million credits, gone for good.\n"
			.. "A landmark brings 35 to 50% more customers, makes every link of the business a quarter stronger, "
			.. "and adds 20,000 to 30,000 a week to the upkeep.\n"
			.. "You can give it up (nothing comes back); closing the business gives it up too. The building "
			.. "itself stays as it is.",
		waypoints = {
			{ planet = "tatooine", cell = 1082877, label = "Chalmun's Cantina (Galactic Guide)" },
		},
	},
	{
		id = "resource_depot",
		title = "Resource Depot",
		sources = { "docs/resource-depot/RESOURCE-DEPOT.md (section 11)" },
		text = "A Resource Depot stores any amount of resources, with no stack limits. Deeds cost 50,000 credits "
			.. "from the Structure Dealer (Resource Depots); there are three styles. It has no upkeep and can't "
			.. "be raided.\n\n"
			.. "Place it like a house. A Depot Link appears in your datapad: it shows the depot's stock from anywhere.\n"
			.. "At the depot's terminal: deposit stacks or all your resources, withdraw any amount, search by stat "
			.. "and read the log.\n"
			.. "Harvesters: with the Depot Link in your datapad, a harvester's Structure Management menu offers "
			.. "Link to Resource Depot. Linked harvesters are emptied into the depot every 10 minutes.\n\n"
			.. "A depot that still holds resources can't be destroyed.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Structure Dealer (Galactic Guide)" },
		},
	},
	{
		id = "banking",
		title = "Banking",
		sources = { "docs/banking/BANKING-V1.md", "custom_scripts/banking/banking_config.lua" },
		text = "Every bank terminal has a Banking menu:\n\n"
			.. "Account overview: your tier, balance and storage.\n"
			.. "Account tiers: Standard (free), Silver, Gold and Platinum. Higher tiers cost a fee every 30 days "
			.. "and give more bank item slots (100 up to 300) and cheaper transfers. From Gold up, your item "
			.. "storage opens at any bank on any planet. The fee is taken at your next bank visit, never for "
			.. "time you were away.\n"
			.. "Transfers: send credits to another character by name (5% fee on Standard, less on higher tiers).\n"
			.. "Account log: your recent fees and transfers.",
	},
	{
		id = "stats",
		title = "Your stats (/stat)",
		sources = { "src/server/zone/managers/skill/StatBreakdown.cpp" },
		text = "Type /stat to see where every number on your character comes from.\n\n"
			.. "The window lists each skill modifier and its parts: skills, worn gear, buffs, buildings, your city "
			.. "and droids. It also shows your health, action and mind pools, your resists and your caps.",
	},
	-- ships with nge_tusken_relics + nge_collections1 + nge_collections2 (Claude 2026-12-13): live only once those are
	{
		id = "rare_finds",
		title = "Rare finds: relics, statuettes and trophies",
		sources = { "DevKit/mods/nge_tusken_relics/README.md", "DevKit/mods/nge_collections1/README.md", "DevKit/mods/nge_collections2/README.md" },
		text = "Some enemies carry rare keepsakes. Place them in your house as decor, or sell them to a junk dealer.\n\n"
			.. "Tusken Raiders: tribal relics such as a spirit mask, a talisman and a bantha braid sling. The Tusken "
			.. "King sometimes carries his rifle as a trophy.\n"
			.. "Imperial and Rebel troops: statuettes of troopers, officers and pilots. Vader, Luke, Han and the other "
			.. "heroes are the rarest.\n"
			.. "Dark Jedi and other dark side Force users, Lord Nyax's cult and the Sith Shadows: holocrons, crystal "
			.. "shards, broken lightsaber hilts and Count Dooku's data disks.\n"
			.. "Pirates and Jabba's, the Valarian and the Borvo gangs: gems, masks and antique weapons.\n"
			.. "Tougher opponents, level 30 and up: now and then a rare weapon trophy, a display piece named after a "
			.. "famous weapon (you can't fight with it). The tougher the foe, the better the chance.",
	},
	-- ships with nge_stage (Claude 2026-12-13); live 2026-12-15
	{
		id = "stage",
		title = "Stage equipment",
		sources = { "DevKit/mods/nge_stage/README.md", "docs/cu-nge/STAGE-EFFECTS.md", "src/server/zone/objects/tangible/components/SoloStageControllerMenuComponent.h" },
		text = "The Furniture Dealer sells stage equipment (NGE Stage Equipment): a Stage Controller (25,000) and fog, "
			.. "smoke and pyrotechnic machines and a backdrop generator (10,000 each).\n\n"
			.. "Place the controller and the machines in the same room of a structure you own or are an admin of. "
			.. "The controller's menu works every machine of that kind in the room (up to 8):\n"
			.. "Fog: start or stop. The fog keeps rolling until you stop it, at most 10 minutes.\n"
			.. "Smoke: small, medium or large burst.\n"
			.. "Pyrotechnics: small, medium or large fire jets, or the finale.\n"
			.. "Backdrop: the generator shows one of 20 holographic backdrops; next, previous or off.\n"
			.. "Stop all stage effects ends everything.\n\n"
			.. "The effects are for show only. The machines need a few seconds to recharge between bursts.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Jawa market (Galactic Guide)" },
		},
	},
	{
		id = "holidays",
		title = "Holidays and events",
		sources = { "screenplays/events/lifeDay.lua", "custom_scripts/world_events/" },
		text = "Life Day runs from 1 to 31 December. Find Kkatamk, a Wookiee who stands near Anchorhead on Tatooine, "
			.. "by the Lake Retreat on Naboo and on Vreni Island on Corellia. Kkatamk sends you to the Wookiee "
			.. "camps on Dathomir, Endor and Yavin 4 to meet the elders, and the trip ends with a gift. You can do it once per character each "
			.. "year. Characters younger than 30 days don't get the gift.\n\n"
			.. "World events, such as a Tusken raid on Mos Eisley, are announced in game when one starts. "
			.. "Join in to fight the waves and earn the event's reward.",
		waypoints = {
			{ planet = "tatooine", x = 130, y = -5384, label = "Kkatamk, Life Day (Galactic Guide)" },
			{ planet = "naboo", x = -5587, y = -34, label = "Kkatamk, Life Day (Galactic Guide)" },
			{ planet = "corellia", x = -5545, y = -6177, label = "Kkatamk, Life Day (Galactic Guide)" },
		},
	},
}
