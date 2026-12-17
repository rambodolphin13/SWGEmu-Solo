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
--   tiers[n]     tier n's numbers, and what it takes to go from tier n to n + 1:
--                  cost            credits taken from the treasury to reach n + 1 (a sink; 0 and no milestones = top)
--                  milestones      {counter, target, label}; counters only count at the current tier
--                  upkeep          credits a week while at tier n, taken from the treasury as the server runs
--                                  (frozen while it is stopped). Unpaid upkeep is debt: no income, no tier up.
--                  patronsPerHour  income types: customers an hour at tier n
--                  dailyIncomeCap  income types: most credits earned per UTC day at tier n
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
