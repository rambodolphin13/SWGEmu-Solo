-- Solo (goal 7): extra loot rolls added to mobiles at load time, by faction or by template name, so the mobile
-- files stay stock. Only mobiles that already drop loot get them. Included first in mobile/serverobjects.lua.
-- Written by DevKit/mods/nge_collections1/tools/loot.py (Claude, 2026-12-13); the tables below are regenerated.

SoloExtraRolls = {}
SoloExtraRolls.byFaction = {
	imperial = {{group = "nge_col_gcw_imperial", chance = 100000}},
	rebel = {{group = "nge_col_gcw_rebel", chance = 100000}},
	pirate = {{group = "nge_col_treasure", chance = 200000}},
	jabba = {{group = "nge_col_treasure", chance = 200000}},
	valarian = {{group = "nge_col_treasure", chance = 200000}},
	borvo = {{group = "nge_col_treasure", chance = 200000}},
}
SoloExtraRolls.byName = {
	{pattern = "dark_jedi", group = "nge_col_force", chance = 500000},
	{pattern = "dark_adept", group = "nge_col_force", chance = 500000},
	{pattern = "dark_side", group = "nge_col_force", chance = 500000},
	{pattern = "lord_nyax", group = "nge_col_force", chance = 500000},
	{pattern = "sith_shadow", group = "nge_col_force", chance = 500000},
}

local soloBaseAddCreatureTemplate = CreatureTemplates.addCreatureTemplate

local function soloAddRoll(lootGroups, group, chance)
	table.insert(lootGroups, {groups = {{group = group, chance = 10000000}}, lootChance = chance})
end

function CreatureTemplates:addCreatureTemplate(obj, file)
	if obj ~= nil and type(obj.lootGroups) == "table" and #obj.lootGroups > 0 then
		local lootGroups = nil
		local function copy()
			if lootGroups == nil then
				lootGroups = {}
				for i, v in ipairs(obj.lootGroups) do lootGroups[i] = v end
			end
			return lootGroups
		end
		local byFaction = SoloExtraRolls.byFaction[obj.faction or ""]
		if byFaction ~= nil then
			for _, r in ipairs(byFaction) do soloAddRoll(copy(), r.group, r.chance) end
		end
		for _, r in ipairs(SoloExtraRolls.byName) do
			if string.find(file, r.pattern, 1, true) ~= nil then soloAddRoll(copy(), r.group, r.chance) end
		end
		if lootGroups ~= nil then obj.lootGroups = lootGroups end
	end
	soloBaseAddCreatureTemplate(self, obj, file)
end
