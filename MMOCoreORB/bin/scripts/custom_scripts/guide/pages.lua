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
			.. "- The Mos Eisley cantina and starport are full of residents who remember you.\n"
			.. "- You can found a business, store resources in a Resource Depot and open a better bank account.\n"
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
		title = "Living World residents",
		sources = { "docs/living-world/LAYER-1-SPEC.md", "custom_scripts/living_world/" },
		text = "The Mos Eisley cantina and starport have regulars: about thirty residents with their own names, "
			.. "trades and daily routines. They come and go with the time of day, sit at tables, dance, play "
			.. "music and wait for shuttles.\n\n"
			.. "Say hello when you're near one. They answer, and they remember you: the next time you meet, "
			.. "they greet you by name. Some chat among themselves while you're around.\n\n"
			.. "More cities and more things for them to do (crafting, trading, hunting) are planned.",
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
		title = "Businesses and Resource Depots",
		sources = { "docs/businesses/BUSINESS-V1.md", "docs/businesses/BUSINESS-V2.md", "custom_scripts/businesses/business_types.lua" },
		text = "You can turn a building you own into the headquarters of a business. It keeps its normal use.\n\n"
			.. "1. Buy a Business License from the Structure Dealer (Business Licenses, 25,000 credits).\n"
			.. "2. Stand inside a building you own and use the license. Pick a type that suits it and a name.\n"
			.. "3. Place the Business Terminal from your inventory in the HQ. It holds the books: treasury, tier, "
			.. "milestones and log.\n\n"
			.. "Mining Company (house, guild hall or tent): link one of your Resource Depots. What its linked "
			.. "harvesters bring in counts toward the milestones. No upkeep at tier I.\n"
			.. "Cantina and Casino (city cantina, large Tatooine house or guild hall): patrons drink and gamble and "
			.. "the business earns, even while you're away. Earnings are capped per day.\n\n"
			.. "Upkeep: each tier has a weekly upkeep, paid from the treasury as the server runs. If the treasury "
			.. "runs dry the rest is owed: no income and no tier up until a deposit pays it. While the server is "
			.. "down upkeep stops, and earnings catch up for at most 48 hours.\n\n"
			.. "Tiers I to V: when every milestone of your tier is met, Raise tier (the cost comes out of the "
			.. "treasury). Up to 3 businesses per character.",
		waypoints = {
			{ planet = "tatooine", x = 3496, y = -4945, label = "Structure Dealer (Galactic Guide)" },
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
	-- ships with nge_stage (Claude 2026-12-13): live only once it is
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
