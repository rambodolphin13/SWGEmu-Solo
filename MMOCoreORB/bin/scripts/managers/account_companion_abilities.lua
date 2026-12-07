-- Solo: account companions.
--
-- How a companion reads the abilities its character has learned. Combat specials sort
-- themselves from the command data (damage, area, damage over time, stuns and knockdowns),
-- so any mix of professions works without a list. This table covers what the command data
-- can't say: heals, cures, buffs and stances. Names are command names, any case.
--
-- Roles:
--   heal        restores health/action damage on someone else or yourself
--   heal_wound  restores wounds
--   heal_mind   restores mind / battle fatigue
--   cure        removes states, poison, disease, fire or bleeding
--   revive      brings back a dead or incapacitated player
--   buff_self   a stance or buff the companion uses on itself
--   buff_group  helps the whole group (squad leader)
--   buff_other  a buff cast on another player
--   threat      pulls enemies onto the companion
--   control     weakens or holds enemies without damage
--   ignore      never used in a fight
--
-- force = true marks Jedi powers: a stand-in has no Force pool yet, so they are listed but not used.

companionAbilityRoles = {
	-- Medic / Doctor
	{ "healDamage", "heal" },
	{ "quickHeal", "heal" },
	{ "firstAid", "cure" },
	{ "tendDamage", "heal" },
	{ "tendDamageTool", "ignore" },
	{ "healWound", "heal_wound" },
	{ "tendWound", "heal_wound" },
	{ "tendWoundsTool", "ignore" },
	{ "healState", "cure" },
	{ "curePoison", "cure" },
	{ "cureDisease", "cure" },
	{ "extinguishFire", "cure" },
	{ "stopBleeding", "cure" },
	{ "revivePlayer", "revive" },
	{ "healEnhance", "buff_other" },
	{ "diagnose", "ignore" },
	{ "dragIncapacitatedPlayer", "ignore" },
	{ "healPet", "ignore" },
	{ "healDroidDamage", "ignore" },
	{ "healDroidWound", "ignore" },

	-- Entertainer
	{ "healMind", "heal_mind" },
	{ "flourish", "ignore" },
	{ "bandFlourish", "ignore" },

	-- Melee stances and shouts
	{ "berserk1", "buff_self" },
	{ "berserk2", "buff_self" },
	{ "centerOfBeing", "buff_self" },
	{ "warcry1", "control" },
	{ "warcry2", "control" },
	{ "intimidate1", "control" },
	{ "intimidate2", "control" },
	{ "taunt", "threat" },

	-- Ranged stances
	{ "aim", "buff_self" },
	{ "takeCover", "buff_self" },
	{ "burstRun", "buff_self" },

	-- Squad Leader
	{ "steadyaim", "buff_group" },
	{ "boostmorale", "buff_group" },
	{ "formup", "buff_group" },
	{ "rally", "buff_group" },
	{ "retreat", "ignore" },
	{ "volleyFire", "ignore" },

	-- Ranger / Scout / Smuggler
	{ "conceal", "ignore" },
	{ "maskscent", "ignore" },
	{ "feignDeath", "ignore" },
	{ "sample", "ignore" },
	{ "sampleDNA", "ignore" },

	-- Jedi
	{ "healAllSelf1", "heal", force = true },
	{ "healAllSelf2", "heal", force = true },
	{ "healAllOther1", "heal", force = true },
	{ "healAllOther2", "heal", force = true },
	{ "healHealthSelf1", "heal", force = true },
	{ "healHealthSelf2", "heal", force = true },
	{ "healActionSelf1", "heal", force = true },
	{ "healActionSelf2", "heal", force = true },
	{ "healMindSelf1", "heal_mind", force = true },
	{ "healMindSelf2", "heal_mind", force = true },
	{ "healHealthWoundOther1", "heal_wound", force = true },
	{ "healHealthWoundOther2", "heal_wound", force = true },
	{ "healHealthWoundSelf1", "heal_wound", force = true },
	{ "healHealthWoundSelf2", "heal_wound", force = true },
	{ "healActionWoundOther1", "heal_wound", force = true },
	{ "healActionWoundOther2", "heal_wound", force = true },
	{ "healActionWoundSelf1", "heal_wound", force = true },
	{ "healActionWoundSelf2", "heal_wound", force = true },
	{ "healMindWoundOther1", "heal_wound", force = true },
	{ "healMindWoundOther2", "heal_wound", force = true },
	{ "healMindWoundSelf1", "heal_wound", force = true },
	{ "healMindWoundSelf2", "heal_wound", force = true },
	{ "healBattleFatigueOther1", "heal_mind", force = true },
	{ "healBattleFatigueOther2", "heal_mind", force = true },
	{ "healBattleFatigueSelf1", "heal_mind", force = true },
	{ "healBattleFatigueSelf2", "heal_mind", force = true },
	{ "healStatesSelf", "cure", force = true },
	{ "healStatesOther", "cure", force = true },
	{ "totalHealSelf", "heal", force = true },
	{ "totalHealOther", "heal", force = true },
	{ "forceCurePoison", "cure", force = true },
	{ "forceCureDisease", "cure", force = true },
	{ "forceRun1", "buff_self", force = true },
	{ "forceRun2", "buff_self", force = true },
	{ "forceRun3", "buff_self", force = true },
	{ "avoidIncapacitation", "buff_self", force = true },
	{ "regainConsciousness", "ignore", force = true },
	{ "transferForce", "ignore", force = true },
	{ "powerBoost", "ignore", force = true },
}
