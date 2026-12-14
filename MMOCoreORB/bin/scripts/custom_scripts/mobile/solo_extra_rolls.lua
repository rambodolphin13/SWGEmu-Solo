-- Solo (goal 7): extra loot rolls added to mobiles at load time, so the mobile files stay stock. Claude, 2026-12-13.
-- Included first in mobile/serverobjects.lua. Each mod adds rules in custom_scripts/mobile/solo_extra_rolls/<mod>.lua:
--   {group = "loot_group", chance = n (of 10,000,000), faction = "x" or nil, pattern = "text in the template name" or nil,
--    humanoid = true (people only), false (creatures only) or nil, minLevel = n or nil, maxLevel = n or nil,
--    anyLoot = true or nil}
-- A rule applies when every field it sets matches. Only mobiles that already drop loot get rolls, unless the rule sets
-- anyLoot (nge_collections5: creature parts from creatures that drop no loot today).

SoloExtraRolls = {rules = {}}

function SoloExtraRolls.add(rules)
	for _, r in ipairs(rules) do table.insert(SoloExtraRolls.rules, r) end
end

-- people, not creatures: a "dressed_" appearance, or a real weapon and no hide
function SoloExtraRolls.isHumanoid(obj)
	if type(obj.templates) == "table" then
		for _, t in ipairs(obj.templates) do
			if type(t) == "string" and string.find(t, "dressed_", 1, true) ~= nil then return true end
		end
	end
	local w = obj.primaryWeapon
	return w ~= nil and w ~= "" and w ~= "unarmed" and w ~= "none" and (obj.hideType == nil or obj.hideType == "")
end

function SoloExtraRolls.matches(r, obj, file)
	if r.faction ~= nil and r.faction ~= (obj.faction or "") then return false end
	if r.pattern ~= nil and string.find(file, r.pattern, 1, true) == nil then return false end
	local level = obj.level or 0
	if r.minLevel ~= nil and level < r.minLevel then return false end
	if r.maxLevel ~= nil and level > r.maxLevel then return false end
	if r.humanoid == true and not SoloExtraRolls.isHumanoid(obj) then return false end
	if r.humanoid == false and SoloExtraRolls.isHumanoid(obj) then return false end
	return true
end

includeFile("../custom_scripts/mobile/solo_extra_rolls/serverobjects.lua")

local soloBaseAddCreatureTemplate = CreatureTemplates.addCreatureTemplate

function CreatureTemplates:addCreatureTemplate(obj, file)
	if obj ~= nil then
		local hasLoot = type(obj.lootGroups) == "table" and #obj.lootGroups > 0
		local lootGroups = nil
		for _, r in ipairs(SoloExtraRolls.rules) do
			if (hasLoot or r.anyLoot) and SoloExtraRolls.matches(r, obj, file) then
				if lootGroups == nil then
					lootGroups = {}
					if hasLoot then
						for i, v in ipairs(obj.lootGroups) do lootGroups[i] = v end
					end
				end
				table.insert(lootGroups, {groups = {{group = r.group, chance = 10000000}}, lootChance = r.chance})
			end
		end
		if lootGroups ~= nil then obj.lootGroups = lootGroups end
	end
	soloBaseAddCreatureTemplate(self, obj, file)
end
