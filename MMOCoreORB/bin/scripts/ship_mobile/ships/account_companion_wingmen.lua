-- Solo: account companion wingmen. A companion whose character is a pilot flies an NPC copy of its own
-- ship's chassis, at a tier set by its pilot skills: account_companion_<chassis>_tier<1-5>.
-- Faction, name and the owner it guards are set by the server (AccountCompanionManager).
local wingmanChassis = {
	"awing", "bwing", "xwing", "ywing", "z95",
	"tiefighter", "tieinterceptor", "tieadvanced", "tieaggressor", "tiebomber", "tieoppressor", "decimator",
	"firespray", "yt1300", "ykl37r",
	"blacksun_heavy_s01", "blacksun_light_s01", "blacksun_medium_s01",
	"hutt_heavy_s01", "hutt_light_s01", "hutt_medium_s01",
}

for _, chassis in ipairs(wingmanChassis) do
	for tier = 1, 5 do
		local name = "account_companion_" .. chassis .. "_tier" .. tier

		ShipAgentTemplates:addShipAgentTemplate(ShipAgent:new {
			template = chassis .. "_tier" .. tier,
			pilotTemplate = "light_fighter_tier" .. tier,
			shipType = "fighter",

			experience = 0,

			lootChance = 0,
			lootRolls = 0,
			lootTable = "",

			minCredits = 0,
			maxCredits = 0,

			aggressive = 0,

			spaceFaction = "",
			alliedFactions = {},
			enemyFactions = {},
			imperialFactionReward = 0,
			rebelFactionReward = 0,

			color1 = 0,
			color2 = 0,
			formationLocation = 0,
			appearance = "",

			tauntType = "",
			tauntAttackChance = 0,
			tauntDefendChance = 0,
			tauntDieChance = 0,

			pvpBitmask = ATTACKABLE,
			shipBitmask = NONE,
			optionsBitmask = AIENABLED,

			customShipAiMap = "companionWingman",

			conversationTemplate = "",
			conversationMobile = "",
			conversationMessage = "",
		}, name)
	end
end
