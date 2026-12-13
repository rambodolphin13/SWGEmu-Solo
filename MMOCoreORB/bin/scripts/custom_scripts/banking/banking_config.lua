-- Solo: banking v1 (GOALS.md goal 22). Plain data, read by BankingManager (C++) the first time a bank terminal's
-- Banking menu is used after a server start. Spec: docs/banking/BANKING-AND-INVESTING.md; what is built:
-- docs/banking/BANKING-V1.md.
--
-- Numbers are placeholders for the owner to tune. A change needs a server restart (no rebuild).
--
-- v1 creates no credits: fees and transfer surcharges are sinks, transfers move credits. Interest is defined
-- per tier but stays off until the offline-time and accounting rules (goals 11 and 16) allow new credits.

BankingConfig = {
	-- Days one tier fee pays for. When it runs out, the next fee is taken from the bank at the next bank visit
	-- (no back-charges for time away); if the bank can't pay, the account drops to Standard.
	periodDays = 30,

	-- Off in v1 (would create credits).
	interestEnabled = false,

	-- Largest single transfer from the Banking menu.
	maxTransfer = 10000000,
}

-- Fields:
--   key            internal name (saved on the character; never rename)
--   name           shown in game
--   fee            credits per period, taken from the bank (a sink); 0 = free
--   minBalance     bank balance needed to open this tier (not to keep it)
--   storage        item slots in the bank (stock is 100). Going down a tier keeps your items; you just can't add
--                  more until you're under the new limit.
--   globalStorage  item storage opens at any bank terminal on any planet, not only your home bank's planet
--   transferFee    percent surcharge on bank transfers and /tip ... bank (stock is 5; minimum 1 credit if > 0)
--   interest       weekly percent on the balance up to interestCap (only when interestEnabled)
BankingTiers = {
	{
		key = "standard",
		name = "Standard",
		fee = 0,
		minBalance = 0,
		storage = 100,
		globalStorage = false,
		transferFee = 5,
		interest = 0,
		interestCap = 0,
		description = "What the bank has always offered.",
	},
	{
		key = "silver",
		name = "Silver",
		fee = 25000,
		minBalance = 250000,
		storage = 150,
		globalStorage = false,
		transferFee = 3,
		interest = 0.1,
		interestCap = 1000000,
		description = "More item storage and cheaper transfers.",
	},
	{
		key = "gold",
		name = "Gold",
		fee = 75000,
		minBalance = 1000000,
		storage = 200,
		globalStorage = true,
		transferFee = 1,
		interest = 0.2,
		interestCap = 5000000,
		description = "Your item storage at any bank on any planet, and nearly free transfers.",
	},
	{
		key = "platinum",
		name = "Platinum",
		fee = 200000,
		minBalance = 5000000,
		storage = 300,
		globalStorage = true,
		transferFee = 0,
		interest = 0.3,
		interestCap = 20000000,
		description = "The largest storage, galaxy-wide, and free transfers.",
	},
}
