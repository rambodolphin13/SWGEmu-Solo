-- Living World: one mobile template and outfit per resident, built from the generated rosters
-- (docs/living-world/LAYER-1-SPEC.md, sections 6.3 and 8). Loaded from custom_scripts/mobile/serverobjects.lua.
-- Template name: lw_res_<resident id>; outfit group: lw_outfit_<resident id>.

includeFile("../custom_scripts/living_world/rosters/mos_eisley.lua")

local function lwResidentTemplate(name, speciesTemplate, outfit)
	return Creature:new {
		customName = name, -- the roster name from the first baseline, so no rename is needed
		socialGroup = "townsperson",
		faction = "townsperson",
		level = 10,
		chanceHit = 0.1,
		damageMin = 1,
		damageMax = 1,
		baseXp = 0,
		baseHAM = 2000,
		baseHAMmax = 2000,
		armor = 0,
		resists = {0,0,0,0,0,0,0,0,0},
		meatType = "",
		meatAmount = 0,
		hideType = "",
		hideAmount = 0,
		boneType = "",
		boneAmount = 0,
		milk = 0,
		tamingChance = 0,
		ferocity = 0,
		pvpBitmask = NONE,
		creatureBitmask = NONE,
		optionsBitmask = AIENABLED,
		diet = HERBIVORE,

		templates = { speciesTemplate },
		outfit = outfit,

		lootGroups = {},
		weapons = {},
		conversationTemplate = "",
		defaultAttack = "",

		primaryWeapon = "unarmed",
		secondaryWeapon = "none",
		primaryAttacks = {},
		secondaryAttacks = {}
	}
end

local function lwAddRoster(roster)
	if (roster == nil) then
		return
	end

	for _, res in ipairs(roster.residents) do
		local items = {}

		for _, item in ipairs(res.outfit) do
			local vars = {}

			for key, value in pairs(item.colors or {}) do
				table.insert(vars, { key, value })
			end

			table.insert(items, { objectTemplate = item.template, customizationVariables = vars })
		end

		local outfitName = "lw_outfit_" .. res.id
		addOutfitGroup(outfitName, { items })

		CreatureTemplates:addCreatureTemplate(lwResidentTemplate(res.name, "object/mobile/" .. res.species .. ".iff", outfitName), "lw_res_" .. res.id)
	end
end

lwAddRoster(LivingWorldRoster_mos_eisley)

includeFile("../custom_scripts/living_world/spike/lw_hunt_mobiles.lua")
