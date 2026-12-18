-- Solo: business types (GOALS.md goal 5). Plain data, read by BusinessManager (C++) the first time a business is
-- used after a server start. Specs: docs/businesses/BUSINESS-TYPES.md and BUSINESS-PROGRESSION.md.
--
-- Numbers are placeholders for the owner to tune.
--
-- Fields:
--   key          internal name (saved on every business of this type; never rename)
--   name         shown in game
--   enabled      false = defined but can't be founded yet
--   hq           HQ building must have one of these in its template path (e.g. "player_house")
--   needsDepot   the business works through a linked Resource Depot (goal 24)
--   description  shown when founding
--   income       (optional) the business earns from simulated customers (v2, BUSINESS-V2.md):
--                  spendPerPatron  credits a patron spends at the bar (x 0.8-1.2 each pass)
--                  gambleShare     share of patrons who also gamble
--                  betPerGambler   credits a gambler wagers (x 0.8-1.2 each pass)
--                  houseEdge       share of wagers the house keeps
--   customers    (optional) what its simulated customers are called in game ("shoppers", "contracts"); default patrons
--   produce      (optional) resource classes it produces into its linked depot from the HQ planet's current spawns
--                (needs needsDepot = true and unitsPerHour in its tiers): Farm, Creature Ranch, Hunters' Guild
--   tiers[n]     tier n's numbers, and what it takes to go from tier n to n + 1:
--                  cost            credits taken from the treasury to reach n + 1 (a sink; 0 and no milestones = top)
--                  milestones      {counter, target, label}; counters only count at the current tier
--                  upkeep          credits a week while at tier n, taken from the treasury as the server runs
--                                  (frozen while it is stopped). Unpaid upkeep is debt: no income, no tier up.
--                  patronsPerHour  income types: customers an hour at tier n
--                  dailyIncomeCap  income types: most credits earned per UTC day at tier n
--                  unitsPerHour    producing types: resource units an hour into the linked depot at tier n
--
-- Counters the server fills in today:
--   units_harvested  units that linked harvesters put in the business's depot
--   resource_types   distinct resources that came in that way
--   credits_invested credits the owner put in the treasury
--   patrons_served   simulated customers served (income types)
--   credits_wagered  credits simulated gamblers bet
--   credits_earned   credits the business earned
--   items_manufactured  items made by factories linked to the business (linksFactories types)
--   product_types    distinct items those factories made at this tier
--   units_produced   resource units a producing type put in its depot (resource_types counts their spawns too)

BusinessConfig = {
	-- Businesses one character may own (BUSINESS-TYPES.md open question; suggested 3).
	maxPerCharacter = 3,

	-- v2 operations (BUSINESS-V2.md; offline-time policy, docs/offline-time/OFFLINE-TIME-POLICY.md).
	operationsIntervalMinutes = 60, -- how often every business runs its upkeep and income
	downtimeCatchUpHours = 48,      -- income for a stopped server is capped at this; upkeep is frozen
	clockJumpDays = 7,              -- a forward clock jump bigger than this while running counts as a stop
	incomeEnabled = true,           -- false: no business earns credits (upkeep still runs)
}

BusinessTypes = {
	{
		key = "mining",
		name = "Mining Company",
		enabled = true,
		hq = { "player_house", "player_guildhall", "player_merchant_tent", "player/city/diner_", "player/city/barn_" }, -- Solo SWG-111: NGE diner and barn
		needsDepot = true,
		description = "Runs your harvesters through a Resource Depot. Everything they bring in counts toward the company's milestones.",
		tiers = {
			{ cost = 50000, upkeep = 0, milestones = {
				{ counter = "units_harvested", target = 250000, label = "Units harvested" },
				{ counter = "resource_types", target = 5, label = "Resource types handled" },
			}},
			{ cost = 150000, upkeep = 5000, milestones = {
				{ counter = "units_harvested", target = 1000000, label = "Units harvested" },
				{ counter = "resource_types", target = 12, label = "Resource types handled" },
			}},
			{ cost = 400000, upkeep = 15000, milestones = {
				{ counter = "units_harvested", target = 3000000, label = "Units harvested" },
				{ counter = "resource_types", target = 25, label = "Resource types handled" },
			}},
			{ cost = 1000000, upkeep = 40000, milestones = {
				{ counter = "units_harvested", target = 8000000, label = "Units harvested" },
				{ counter = "resource_types", target = 40, label = "Resource types handled" },
			}},
			{ cost = 0, upkeep = 80000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "manufacturing",
		name = "Manufacturing Works",
		-- Links your factories (Business -> Link a factory); everything they make counts toward the milestones.
		-- Makes no credits: its output is the factories' real items. Upkeep and tier costs are its sinks.
		enabled = true,
		hq = { "player_house", "player_guildhall", "player_merchant_tent", "player/city/diner_", "player/city/barn_" }, -- Solo SWG-111: NGE diner and barn
		needsDepot = false,
		linksFactories = true,
		description = "Runs your factories as one company. Everything they make counts toward the works' milestones; the factories keep working exactly as before.",
		tiers = {
			{ cost = 50000, upkeep = 0, maxFactories = 2, milestones = {
				{ counter = "items_manufactured", target = 5000, label = "Items manufactured" },
				{ counter = "product_types", target = 3, label = "Different products" },
			}},
			{ cost = 150000, upkeep = 5000, maxFactories = 4, milestones = {
				{ counter = "items_manufactured", target = 25000, label = "Items manufactured" },
				{ counter = "product_types", target = 6, label = "Different products" },
			}},
			{ cost = 400000, upkeep = 15000, maxFactories = 6, milestones = {
				{ counter = "items_manufactured", target = 100000, label = "Items manufactured" },
				{ counter = "product_types", target = 10, label = "Different products" },
			}},
			{ cost = 1000000, upkeep = 40000, maxFactories = 8, milestones = {
				{ counter = "items_manufactured", target = 300000, label = "Items manufactured" },
				{ counter = "product_types", target = 15, label = "Different products" },
			}},
			{ cost = 0, upkeep = 80000, maxFactories = 10, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "cantina_casino",
		name = "Cantina and Casino",
		-- v2: earns from simulated patrons (credits created, capped per day and to downtimeCatchUpHours of downtime,
		-- every credit in log/economy-ledger.jsonl). Upkeep and tier costs are its sinks.
		enabled = true,
		hq = { "cantina", "player_house_tatooine_large", "player_guildhall", "player/city/diner_" }, -- Solo SWG-111: NGE diner
		needsDepot = false,
		description = "A bar with tables in the back. Patrons drink, gamblers play, and the house keeps its edge. Earns while you're away; pays weekly upkeep from its treasury.",
		income = { spendPerPatron = 20, gambleShare = 0.3, betPerGambler = 250, houseEdge = 0.08 },
		-- Tier I nets about 4,800 a day after upkeep; tier V about 40,000. Placeholders for the owner to tune.
		tiers = {
			{ cost = 75000, upkeep = 10000, patronsPerHour = 12, dailyIncomeCap = 7000, milestones = {
				{ counter = "patrons_served", target = 300, label = "Patrons served" },
				{ counter = "credits_wagered", target = 50000, label = "Credits wagered" },
			}},
			{ cost = 200000, upkeep = 25000, patronsPerHour = 24, dailyIncomeCap = 14000, milestones = {
				{ counter = "patrons_served", target = 2000, label = "Patrons served" },
				{ counter = "credits_wagered", target = 300000, label = "Credits wagered" },
			}},
			{ cost = 500000, upkeep = 50000, patronsPerHour = 36, dailyIncomeCap = 25000, milestones = {
				{ counter = "patrons_served", target = 6000, label = "Patrons served" },
				{ counter = "credits_wagered", target = 1000000, label = "Credits wagered" },
			}},
			{ cost = 1200000, upkeep = 90000, patronsPerHour = 48, dailyIncomeCap = 40000, milestones = {
				{ counter = "patrons_served", target = 15000, label = "Patrons served" },
				{ counter = "credits_wagered", target = 3000000, label = "Credits wagered" },
			}},
			{ cost = 0, upkeep = 140000, patronsPerHour = 60, dailyIncomeCap = 60000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "entertainment_troupe",
		name = "Entertainment Troupe",
		-- Creates credits (ticket sales from simulated audiences), like the Cantina and Casino. On since 2026-12-17
		-- (owner's yes). BUSINESS-TYPES.md section 6; numbers in BUSINESS-V2.md "More income types".
		enabled = true,
		hq = { "theater", "player_guildhall", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "A troupe of dancers and musicians that puts on shows. Audiences buy tickets, even while you're away; pays weekly upkeep from its treasury.",
		income = { spendPerPatron = 30, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		-- Tier I: 8 an hour x 30 = about 5,760 a day (cap 6,000), about 4,600 a day net of upkeep.
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 8, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 250, label = "Audience members" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 16, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 1600, label = "Audience members" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 24, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 5000, label = "Audience members" },
				{ counter = "credits_earned", target = 500000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 32, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 12000, label = "Audience members" },
				{ counter = "credits_earned", target = 1500000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 40, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "medical_clinic",
		name = "Medical Clinic",
		-- Creates credits (treatments for simulated patients). On since 2026-12-17 (owner's yes).
		-- BUSINESS-TYPES.md section 7; numbers in BUSINESS-V2.md "More income types".
		enabled = true,
		hq = { "hospital", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "Doctors treat wounds and sell buff packages. Patients pay for treatment, even while you're away; pays weekly upkeep from its treasury.",
		income = { spendPerPatron = 45, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		-- Tier I: 5 an hour x 45 = about 5,400 a day (cap 5,500), about 4,300 a day net of upkeep.
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 5, dailyIncomeCap = 5500, milestones = {
				{ counter = "patrons_served", target = 150, label = "Patients treated" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 160000, upkeep = 20000, patronsPerHour = 10, dailyIncomeCap = 11000, milestones = {
				{ counter = "patrons_served", target = 1000, label = "Patients treated" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 400000, upkeep = 40000, patronsPerHour = 15, dailyIncomeCap = 16500, milestones = {
				{ counter = "patrons_served", target = 3000, label = "Patients treated" },
				{ counter = "credits_earned", target = 450000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 72000, patronsPerHour = 20, dailyIncomeCap = 22000, milestones = {
				{ counter = "patrons_served", target = 8000, label = "Patients treated" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 112000, patronsPerHour = 25, dailyIncomeCap = 27500, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "trading_house",
		name = "Trading House",
		-- Retail: simulated shoppers. BUSINESS-TYPES.md section 3. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_merchant_tent", "player_house", "player_guildhall", "player/city/diner_" },
		needsDepot = false,
		description = "A shop and trade office. Shoppers buy from its shelves, even while you're away; pays weekly upkeep from its treasury.",
		customers = "shoppers",
		income = { spendPerPatron = 50, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 5, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 200, label = "Shoppers served" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 10, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 1200, label = "Shoppers served" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 15, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 4000, label = "Shoppers served" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 20, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 9600, label = "Shoppers served" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 25, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "casino",
		name = "Casino",
		-- Standalone casino: every guest gambles (the Cantina and Casino is the bar-first version). BUSINESS-TYPES.md section 5. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "cantina", "player_guildhall", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large", "player/city/diner_" },
		needsDepot = false,
		description = "A gambling hall: the house keeps an edge on every bet, even while you're away; pays weekly upkeep from its treasury.",
		customers = "guests",
		income = { spendPerPatron = 10, gambleShare = 1, betPerGambler = 300, houseEdge = 0.1 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 6, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 250, label = "Guests" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 12, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 1500, label = "Guests" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 18, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 5000, label = "Guests" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 24, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 12000, label = "Guests" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 30, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "mercenary_company",
		name = "Mercenary Company",
		-- Simulated contracts (companions as staff are Codex's G2; not needed for v1). BUSINESS-TYPES.md section 9. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_guildhall", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "Hired guns take security and escort contracts, even while you're away; pays weekly upkeep from its treasury.",
		customers = "contracts",
		income = { spendPerPatron = 500, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 0.5, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 20, label = "Contracts completed" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 1, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 120, label = "Contracts completed" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 1.5, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 400, label = "Contracts completed" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 2, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 960, label = "Contracts completed" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 2.5, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "bounty_hunters_guild",
		name = "Bounty Hunters' Guild",
		-- Simulated bounties. BUSINESS-TYPES.md section 10. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_guildhall", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "Hunters take bounties off the board and bring in the rewards, even while you're away; pays weekly upkeep from its treasury.",
		customers = "bounties",
		income = { spendPerPatron = 750, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 0.333, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 14, label = "Bounties collected" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 0.667, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 84, label = "Bounties collected" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 1, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 280, label = "Bounties collected" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 1.333, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 672, label = "Bounties collected" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 1.667, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "hunters_guild",
		name = "Hunters' Guild",
		-- Produces wild creature resources from the HQ planet's current spawns into its linked depot, plus trophy sales. BUSINESS-TYPES.md section 11. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_guildhall", "player_house", "player/city/barn_" },
		needsDepot = true,
		description = "Hunters bring back meat, hide and bone to its Resource Depot and sell trophies, even while you're away; pays weekly upkeep from its treasury.",
		customers = "hunts",
		produce = { "meat_wild", "meat_herbivore", "meat_carnivore", "meat_avian", "hide_wooly", "hide_bristley", "hide_leathery", "hide_scaley", "bone_mammal", "bone_avian" },
		income = { spendPerPatron = 200, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 1, dailyIncomeCap = 4800, unitsPerHour = 120, milestones = {
				{ counter = "patrons_served", target = 20, label = "Hunts" },
				{ counter = "units_produced", target = 2500, label = "Units produced" },
				{ counter = "credits_earned", target = 24000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 2, dailyIncomeCap = 9600, unitsPerHour = 240, milestones = {
				{ counter = "patrons_served", target = 120, label = "Hunts" },
				{ counter = "units_produced", target = 15000, label = "Units produced" },
				{ counter = "credits_earned", target = 120000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 3, dailyIncomeCap = 14400, unitsPerHour = 360, milestones = {
				{ counter = "patrons_served", target = 400, label = "Hunts" },
				{ counter = "units_produced", target = 50000, label = "Units produced" },
				{ counter = "credits_earned", target = 384000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 4, dailyIncomeCap = 19200, unitsPerHour = 480, milestones = {
				{ counter = "patrons_served", target = 960, label = "Hunts" },
				{ counter = "units_produced", target = 120000, label = "Units produced" },
				{ counter = "credits_earned", target = 1120000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 5, dailyIncomeCap = 24000, unitsPerHour = 600, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "smugglers_guild",
		name = "Smugglers' Guild",
		-- Simulated runs. BUSINESS-TYPES.md section 12. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_guildhall", "cantina", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "Smugglers run contraband for a cut, even while you're away; pays weekly upkeep from its treasury.",
		customers = "runs",
		income = { spendPerPatron = 1000, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 0.25, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 10, label = "Runs made" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 0.5, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 60, label = "Runs made" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 0.75, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 200, label = "Runs made" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 1, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 480, label = "Runs made" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 1.25, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "space_trading_company",
		name = "Space Trading Company",
		-- Simulated cargo runs (real ships are Codex's JTL lane). BUSINESS-TYPES.md section 8. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_garage", "player_guildhall", "shuttleport_", "player_house_corellia_large", "player_house_generic_large", "player_house_naboo_large", "player_house_tatooine_large" },
		needsDepot = false,
		description = "Freighters haul cargo between worlds for fees, even while you're away; pays weekly upkeep from its treasury.",
		customers = "cargo runs",
		income = { spendPerPatron = 1250, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 0.2, dailyIncomeCap = 6000, milestones = {
				{ counter = "patrons_served", target = 8, label = "Cargo runs" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 0.4, dailyIncomeCap = 12000, milestones = {
				{ counter = "patrons_served", target = 48, label = "Cargo runs" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 0.6, dailyIncomeCap = 18000, milestones = {
				{ counter = "patrons_served", target = 160, label = "Cargo runs" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 0.8, dailyIncomeCap = 24000, milestones = {
				{ counter = "patrons_served", target = 384, label = "Cargo runs" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 1, dailyIncomeCap = 30000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "creature_ranch",
		name = "Creature Ranch",
		-- Produces domesticated creature resources from the HQ planet's current spawns into its linked depot, plus livestock sales. BUSINESS-TYPES.md section 13. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player/city/barn_", "player_house", "player_garage" },
		needsDepot = true,
		description = "Herds raised for meat, milk, eggs and wool go into its Resource Depot, and buyers purchase livestock, even while you're away; pays weekly upkeep from its treasury.",
		customers = "livestock buyers",
		produce = { "meat_domesticated", "milk_domesticated", "meat_egg", "hide_wooly" },
		income = { spendPerPatron = 150, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 1.5, dailyIncomeCap = 5000, unitsPerHour = 150, milestones = {
				{ counter = "patrons_served", target = 30, label = "Livestock sold" },
				{ counter = "units_produced", target = 3000, label = "Units produced" },
				{ counter = "credits_earned", target = 24000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 3, dailyIncomeCap = 10000, unitsPerHour = 300, milestones = {
				{ counter = "patrons_served", target = 180, label = "Livestock sold" },
				{ counter = "units_produced", target = 18000, label = "Units produced" },
				{ counter = "credits_earned", target = 120000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 4.5, dailyIncomeCap = 15000, unitsPerHour = 450, milestones = {
				{ counter = "patrons_served", target = 600, label = "Livestock sold" },
				{ counter = "units_produced", target = 60000, label = "Units produced" },
				{ counter = "credits_earned", target = 384000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 6, dailyIncomeCap = 20000, unitsPerHour = 600, milestones = {
				{ counter = "patrons_served", target = 1440, label = "Livestock sold" },
				{ counter = "units_produced", target = 144000, label = "Units produced" },
				{ counter = "credits_earned", target = 1120000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 7.5, dailyIncomeCap = 25000, unitsPerHour = 750, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "farm",
		name = "Farm",
		-- Produces domesticated crops from the HQ planet's current spawns into its linked depot, plus market sales. BUSINESS-TYPES.md new section 15 (owner 2026-12-17: "with the creature ranch we should have a farm"). Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player/city/barn_", "player_house", "player_merchant_tent" },
		needsDepot = true,
		description = "Fields of grain, vegetables and fruit fill its Resource Depot at harvest, and market buyers purchase produce, even while you're away; pays weekly upkeep from its treasury.",
		customers = "market buyers",
		produce = { "corn_domesticated", "wheat_domesticated", "oats_domesticated", "rice_domesticated", "vegetable_greens", "vegetable_beans", "vegetable_tubers", "vegetable_fungi", "fruit_fruits", "fruit_berries" },
		income = { spendPerPatron = 40, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 4, dailyIncomeCap = 4000, unitsPerHour = 200, milestones = {
				{ counter = "patrons_served", target = 100, label = "Market buyers" },
				{ counter = "units_produced", target = 4000, label = "Units produced" },
				{ counter = "credits_earned", target = 24000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 8, dailyIncomeCap = 8000, unitsPerHour = 400, milestones = {
				{ counter = "patrons_served", target = 600, label = "Market buyers" },
				{ counter = "units_produced", target = 24000, label = "Units produced" },
				{ counter = "credits_earned", target = 120000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 12, dailyIncomeCap = 12000, unitsPerHour = 600, milestones = {
				{ counter = "patrons_served", target = 2000, label = "Market buyers" },
				{ counter = "units_produced", target = 80000, label = "Units produced" },
				{ counter = "credits_earned", target = 384000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 16, dailyIncomeCap = 16000, unitsPerHour = 800, milestones = {
				{ counter = "patrons_served", target = 4800, label = "Market buyers" },
				{ counter = "units_produced", target = 192000, label = "Units produced" },
				{ counter = "credits_earned", target = 1120000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 20, dailyIncomeCap = 20000, unitsPerHour = 1000, milestones = {} }, -- tier V: the top
		},
	},
	{
		key = "property_company",
		name = "Property Company",
		-- Simulated tenants (real player-to-NPC rentals later). BUSINESS-TYPES.md section 14. Business types v4 (2026-12-17 night): sandbox only until the owner turns it on.
		enabled = false,
		hq = { "player_house", "player_guildhall" },
		needsDepot = false,
		description = "Rents out rooms and homes; tenants pay rent, even while you're away; pays weekly upkeep from its treasury.",
		customers = "rent payments",
		income = { spendPerPatron = 60, gambleShare = 0, betPerGambler = 0, houseEdge = 0 },
		tiers = {
			{ cost = 60000, upkeep = 8000, patronsPerHour = 4, dailyIncomeCap = 5500, milestones = {
				{ counter = "patrons_served", target = 200, label = "Rents collected" },
				{ counter = "credits_earned", target = 30000, label = "Credits earned" },
			}},
			{ cost = 170000, upkeep = 20000, patronsPerHour = 8, dailyIncomeCap = 11000, milestones = {
				{ counter = "patrons_served", target = 1200, label = "Rents collected" },
				{ counter = "credits_earned", target = 150000, label = "Credits earned" },
			}},
			{ cost = 420000, upkeep = 42000, patronsPerHour = 12, dailyIncomeCap = 16500, milestones = {
				{ counter = "patrons_served", target = 4000, label = "Rents collected" },
				{ counter = "credits_earned", target = 480000, label = "Credits earned" },
			}},
			{ cost = 1000000, upkeep = 75000, patronsPerHour = 16, dailyIncomeCap = 22000, milestones = {
				{ counter = "patrons_served", target = 9600, label = "Rents collected" },
				{ counter = "credits_earned", target = 1400000, label = "Credits earned" },
			}},
			{ cost = 0, upkeep = 120000, patronsPerHour = 20, dailyIncomeCap = 27500, milestones = {} }, -- tier V: the top
		},
	},
}

-- v3 upgrade tracks (docs/businesses/BUSINESS-V3-DRAFT.md). Bought from the business terminal (Business -> Upgrades):
-- the cost comes from the treasury (a sink), the build takes `hours` of server time (paused while the server is stopped
-- or upkeep is overdue), one build at a time, and a track's level can't exceed the business's tier.
--   effect   "upkeep" (multiplies weekly upkeep), "income" (patrons an hour and the daily cap),
--            "milestones" (per-tier milestone progress; lifetime totals and the ledger keep the real amounts)
--   perLevel the change per level (-0.08 = 8 % less per level)
--   needsIncome  only offered to types with an `income` table
-- A type may list `upgrades = { ... }` to choose its tracks; without it, it gets every track it qualifies for.
-- Numbers are placeholders for the owner to tune.
BusinessUpgrades = {
	{
		key = "efficiency", name = "Efficiency", effect = "upkeep", perLevel = -0.08,
		description = "Cheaper running costs: 8 % less upkeep a level.",
		levels = {
			{ cost = 20000, hours = 1 },
			{ cost = 60000, hours = 4 },
			{ cost = 150000, hours = 12 },
			{ cost = 350000, hours = 24 },
			{ cost = 800000, hours = 48 },
		},
	},
	{
		key = "capacity", name = "Capacity", effect = "income", perLevel = 0.10, needsIncome = true,
		description = "More seats and staff: 10 % more customers and a 10 % higher daily limit a level.",
		levels = {
			{ cost = 30000, hours = 1 },
			{ cost = 90000, hours = 4 },
			{ cost = 220000, hours = 12 },
			{ cost = 500000, hours = 24 },
			{ cost = 1100000, hours = 48 },
		},
	},
	{
		key = "prestige", name = "Prestige", effect = "milestones", perLevel = 0.10,
		description = "Word gets around: milestones fill 10 % faster a level.",
		levels = {
			{ cost = 25000, hours = 1 },
			{ cost = 75000, hours = 4 },
			{ cost = 180000, hours = 12 },
			{ cost = 420000, hours = 24 },
			{ cost = 950000, hours = 48 },
		},
	},
}

-- ---------------------------------------------------------------- shared features (2026-12-17 night)
-- Owner, 2026-12-17: "work on" co-owned and guild-owned businesses, landmarks, links, staff, city tax and growth, and
-- supply chains. Specs: docs/businesses/BUSINESS-PROGRESSION.md sections 1, 2 and 5 and BUSINESS-TYPES.md "Supply
-- chains"; what v1 does: docs/businesses/BUSINESS-V4.md. Numbers are placeholders for the owner to tune.

BusinessFeatures = {
	maxPartners = 4,                 -- co-owners besides the founder (Business -> Partners)
	guildOwnership = true,           -- Business -> Make guild-owned: guild leader and officers run it, members see it
	cityTaxShare = 0.05,             -- share of income a business with its HQ in a player city pays the city treasury
	cityResidents = { 1, 2, 3, 4, 5 },  -- citizens an open business adds to its player city's size, by tier
	linkSlots = { 2, 2, 3, 3, 4 },   -- links a business can have, by tier
	staffSlots = { 2, 3, 4, 5, 6 },  -- workers a business can hire, by tier
	maxLinkBonus = 0.25,             -- most all links together add (customers, and production for producing types)
	maxStaffBonus = 0.25,            -- most all staff together add
}

-- Natural pairs (BUSINESS-PROGRESSION.md "Link table"). Businesses with the same owner, a shared partner or the same
-- guild can link; both get `bonus` x the link level (the lower of the two tiers) while both are open.
-- Supply links: every pass the buyer (b) buys `unitsPerHour` x level of `supply` resources from the supplier's (a)
-- Resource Depot at `pricePerUnit` credits (treasury to treasury, no new credits), and the buyer's bonus needs the last
-- delivery in full.
BusinessLinks = {
	{ a = "farm", b = "cantina_casino", bonus = 0.05, label = "Fresh food for the kitchen",
		supply = { "vegetable", "fruit", "corn", "wheat", "oats", "rice" }, unitsPerHour = 10, pricePerUnit = 3 },
	{ a = "creature_ranch", b = "cantina_casino", bonus = 0.04, label = "Meat, milk and eggs for the kitchen",
		supply = { "meat_domesticated", "milk_domesticated", "meat_egg" }, unitsPerHour = 8, pricePerUnit = 4 },
	{ a = "farm", b = "creature_ranch", bonus = 0.04, label = "Feed for the herds",
		supply = { "corn", "wheat", "oats" }, unitsPerHour = 15, pricePerUnit = 2 },
	{ a = "mining", b = "space_trading_company", bonus = 0.04, label = "Bulk ore exports",
		supply = {}, unitsPerHour = 20, pricePerUnit = 3 },
	{ a = "hunters_guild", b = "creature_ranch", bonus = 0.03, label = "Live captures for breeding" },
	{ a = "manufacturing", b = "trading_house", bonus = 0.04, label = "Restocked shelves" },
	{ a = "manufacturing", b = "mercenary_company", bonus = 0.04, label = "Better gear" },
	{ a = "cantina_casino", b = "casino", bonus = 0.05, label = "Drinkers gamble, winners drink" },
	{ a = "entertainment_troupe", b = "cantina_casino", bonus = 0.05, label = "Star nights" },
	{ a = "entertainment_troupe", b = "casino", bonus = 0.04, label = "Headline shows" },
	{ a = "creature_ranch", b = "casino", bonus = 0.04, label = "Creature races" },
	{ a = "medical_clinic", b = "mercenary_company", bonus = 0.05, label = "Field hospital" },
	{ a = "medical_clinic", b = "bounty_hunters_guild", bonus = 0.04, label = "Patched up between hunts" },
	{ a = "trading_house", b = "space_trading_company", bonus = 0.05, label = "Imports and exports" },
	{ a = "smugglers_guild", b = "space_trading_company", bonus = 0.05, label = "Hidden holds" },
	{ a = "smugglers_guild", b = "cantina_casino", bonus = 0.04, label = "Back-room deals" },
	{ a = "bounty_hunters_guild", b = "cantina_casino", bonus = 0.03, label = "Warrants on the wall" },
	{ a = "mercenary_company", b = "bounty_hunters_guild", bonus = 0.04, label = "Joint operations" },
	{ a = "property_company", b = "trading_house", bonus = 0.03, label = "Tenants shop nearby" },
	{ a = "property_company", b = "cantina_casino", bonus = 0.03, label = "Tenants drink nearby" },
}

-- Workers (owner, 2026-12-17: "the business's workers should be added, but not fully part of the living world"). They
-- stand around the Business Terminal while the business is open (unattackable, no Living World behaviour), add their
-- bonus, and their wages go on the weekly upkeep. Mining and Manufacturing have none yet (they earn no customers).
BusinessStaff = {
	{ key = "bartender", name = "Bartender", mobile = "bartender", mood = "neutral", types = { "cantina_casino", "casino" }, wage = 1500, bonus = 0.04 },
	{ key = "croupier", name = "Croupier", mobile = "businessman", mood = "neutral", types = { "casino", "cantina_casino" }, wage = 1800, bonus = 0.05 },
	{ key = "shopkeeper", name = "Shopkeeper", mobile = "businessman", mood = "conversation", types = { "trading_house" }, wage = 1500, bonus = 0.05 },
	{ key = "performer", name = "Performer", mobile = "entertainer", mood = "entertained", types = { "entertainment_troupe", "cantina_casino" }, wage = 1600, bonus = 0.05 },
	{ key = "nurse", name = "Nurse", mobile = "medic", mood = "calm", types = { "medical_clinic" }, wage = 1700, bonus = 0.05 },
	{ key = "farmhand", name = "Farmhand", mobile = "farmer", mood = "neutral", types = { "farm" }, wage = 1200, bonus = 0.05 },
	{ key = "rancher", name = "Rancher", mobile = "farmer_rancher", mood = "neutral", types = { "creature_ranch" }, wage = 1300, bonus = 0.05 },
	{ key = "tracker", name = "Tracker", mobile = "bounty_hunter", mood = "neutral", types = { "hunters_guild", "bounty_hunters_guild" }, wage = 1800, bonus = 0.05 },
	{ key = "guard", name = "Guard", mobile = "bodyguard", mood = "neutral", types = { "mercenary_company", "smugglers_guild" }, wage = 1800, bonus = 0.05 },
	{ key = "clerk", name = "Clerk", mobile = "businessman", mood = "conversation", types = { "space_trading_company", "property_company", "smugglers_guild", "trading_house" }, wage = 1400, bonus = 0.04 },
}

-- Landmarks (BUSINESS-PROGRESSION.md section 2): famous places in NPC cities. One business on the server runs each;
-- it needs `minTier` and a `buyIn` from the treasury (a sink), and adds `traffic` customers, `hub` to every link of the
-- business, and `upkeep` a week. `cell` is a cell of the building (from the city screenplays; not used by v1 yet).
BusinessLandmarks = {
	{ key = "mos_eisley_cantina", name = "Chalmun's Cantina, Mos Eisley", zone = "tatooine", cell = 1082877, types = { "cantina_casino" },
		minTier = 3, buyIn = 1500000, upkeep = 30000, traffic = 0.5, hub = 0.25 },
	{ key = "mos_espa_cantina", name = "Mos Espa Cantina", zone = "tatooine", cell = 1256058, types = { "cantina_casino" },
		minTier = 3, buyIn = 1000000, upkeep = 20000, traffic = 0.35, hub = 0.25 },
	{ key = "theed_cantina", name = "Theed Cantina", zone = "naboo", cell = 91, types = { "cantina_casino" },
		minTier = 3, buyIn = 1200000, upkeep = 25000, traffic = 0.4, hub = 0.25 },
	{ key = "coronet_cantina", name = "Coronet Cantina", zone = "corellia", cell = 8105496, types = { "cantina_casino" },
		minTier = 3, buyIn = 1200000, upkeep = 25000, traffic = 0.4, hub = 0.25 },
	{ key = "lucky_despot", name = "Lucky Despot, Mos Eisley", zone = "tatooine", cell = 1076949, types = { "casino", "cantina_casino" },
		minTier = 3, buyIn = 1500000, upkeep = 30000, traffic = 0.5, hub = 0.25 },
	{ key = "mos_eisley_starport", name = "Mos Eisley Starport", zone = "tatooine", cell = 1106372, types = { "space_trading_company", "trading_house", "smugglers_guild" },
		minTier = 3, buyIn = 1500000, upkeep = 30000, traffic = 0.5, hub = 0.25 },
	{ key = "mos_eisley_theater", name = "Mos Eisley Theater", zone = "tatooine", cell = 1105851, types = { "entertainment_troupe" },
		minTier = 3, buyIn = 1000000, upkeep = 20000, traffic = 0.4, hub = 0.25 },
}
