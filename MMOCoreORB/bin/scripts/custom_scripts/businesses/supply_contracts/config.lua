-- Solo: supply contracts v2 settings and order templates (G6 First Shared Contract).
-- Spec: docs/businesses/SUPPLY-CONTRACTS-V1.md and SUPPLY-CONTRACTS-V2-DESIGN.md §17. Numbers are placeholders for
-- the owner to tune. Order terms are copied into terms.log when an order is created: editing a template later
-- changes new orders only.
--
-- Plain data. Read by supply_contracts.lua (core3) and by the tests. Order template fields:
--   key            internal name of the template (orders remember it; never rename)
--   issuer         who pays: kind ("city_business" in v1; "player_business" later), id, name, account
--                  (the ledger account the payout is escrowed from)
--   destination    where the goods go (the board shows it): planet, city, building, cell, label
--   contact        who to talk to (the board and journal show it)
--   goods          what is wanted: kind ("item"), template (exact server template), label (shown)
--   quantity       units (stack use counts add up; an item without a count is 1)
--   qualify        the quality rule: template must match exactly; maxConditionDamage (0 = undamaged only).
--                  Only items in the top level of the supplier's own inventory count (not equipped, not in bags).
--   payout         credits paid once on settlement (escrowed from issuer.account when the order is created)
--   feeRate        share of the payout kept as a fee (0 in v1)
--   durationHours  deadline after creation
--   nextJob        optional follow-up the contact offers after settlement (milestone C step 5; read by the board)

SupplyContractsConfig = {
	enabled = true,
	tickMs = 2000,                -- the worker's tick (all ledger changes happen inside it)
	dir = "supply_contracts/",    -- under bin/: ledger.lua, requests.txt, status.json
	claimMinutes = 30,            -- a claim holds the order this long; submitting does not need a claim
	feeAccount = "fees:mos_eisley",
	orderPrefix = "sc",
	maxEvents = 500,
	maxCredits = 2000000000,      -- a bank above this cannot take a payout ("full wallet"; core3 credits are int32)
	-- Design §2 / drill V0: when a world save is proven to copy a worker task all-or-nothing, a step with no proof
	-- whose item is gone after a restart counts as "not taken" (E7, E9). Until then such cases go to review.
	snapshotsTaskAtomic = false,

	-- Ledger accounts funded on the first start (and only then). v1: the city pays for its own kitchen.
	seedAccounts = {
		["city:mos_eisley"] = 20000,
	},

	-- Templates kept open: when none of a template's orders is open, claimed, held or settling, the worker
	-- creates one (if the account can fund it).
	keepOpen = { "mos_eisley_cantina_maroj" },

	-- Bot characters (lowercase first names) are recorded as claimant kind "bot". Keep in step with
	-- WorldEventRunner.botNames / DevKit swgkit/playerbots.py.
	botNames = { lirava = true },
	botGraceSeconds = 24 * 3600, -- first day of each 72-hour order belongs to players
	botReserve = 10000,          -- leave half the initial city seed free for player orders
}

SupplyContractTemplates = {
	mos_eisley_cantina_maroj = {
		key = "mos_eisley_cantina_maroj",
		issuer = {
			kind = "city_business",
			id = "mos_eisley_cantina_kitchen",
			name = "Mos Eisley Cantina kitchen",
			account = "city:mos_eisley",
		},
		destination = {
			planet = "tatooine",
			city = "mos_eisley",
			building = "Mos Eisley Cantina",
			cell = 1082877, -- the cantina's main room (living_world/venues/mos_eisley.lua)
			label = "Cantina kitchen, Mos Eisley",
		},
		contact = { name = "Cantina kitchen steward", where = "Mos Eisley Cantina, main room" },
		goods = {
			kind = "item",
			template = "object/tangible/food/foraged/foraged_fruit_s1.iff",
			label = "Maroj melons",
			howToGet = "Forage anywhere (Scout: Novice), or buy them from another player.",
		},
		quantity = 10,
		qualify = {
			template = "object/tangible/food/foraged/foraged_fruit_s1.iff",
			maxConditionDamage = 0,
		},
		payout = 2000,
		feeRate = 0,
		durationHours = 72,
		nextJob = { key = "mos_eisley_cantina_maroj", text = "The kitchen will want more melons next week." },
	},
}
