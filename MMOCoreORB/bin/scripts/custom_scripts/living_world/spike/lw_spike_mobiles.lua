-- Living World, phase A spike: resident templates and outfits.
-- See docs/living-world/LAYER-1-SPEC.md. Throwaway: replaced by generated rosters in phase B.
--
-- A1 question: does a base species mobile (object/mobile/human_male.iff) wearing an outfit that
-- includes a hair object look like a player? lw_spike_bald_male has the same clothes and no hair,
-- for comparison.

lw_spike_outfit_male_hair = {
	{
		{objectTemplate = "object/tangible/hair/human/hair_human_male_s05.iff", customizationVariables = {{"/private/index_color_1", 4}} },
		{objectTemplate = "object/tangible/wearables/shirt/shirt_s16.iff", customizationVariables = {{"/private/index_color_1", 40}} },
		{objectTemplate = "object/tangible/wearables/vest/vest_s05.iff", customizationVariables = {{"/private/index_color_2", 212}} },
		{objectTemplate = "object/tangible/wearables/pants/pants_s12.iff", customizationVariables = {} },
		{objectTemplate = "object/tangible/wearables/shoes/shoes_s01.iff", customizationVariables = {} }
	}
}
addOutfitGroup("lw_spike_outfit_male_hair", lw_spike_outfit_male_hair)

lw_spike_outfit_male_bald = {
	{
		{objectTemplate = "object/tangible/wearables/shirt/shirt_s16.iff", customizationVariables = {{"/private/index_color_1", 40}} },
		{objectTemplate = "object/tangible/wearables/vest/vest_s05.iff", customizationVariables = {{"/private/index_color_2", 212}} },
		{objectTemplate = "object/tangible/wearables/pants/pants_s12.iff", customizationVariables = {} },
		{objectTemplate = "object/tangible/wearables/shoes/shoes_s01.iff", customizationVariables = {} }
	}
}
addOutfitGroup("lw_spike_outfit_male_bald", lw_spike_outfit_male_bald)

lw_spike_outfit_female_hair = {
	{
		{objectTemplate = "object/tangible/hair/human/hair_human_female_s05.iff", customizationVariables = {{"/private/index_color_1", 9}} },
		{objectTemplate = "object/tangible/wearables/dress/dress_s05.iff", customizationVariables = {} },
		{objectTemplate = "object/tangible/wearables/shoes/shoes_s01.iff", customizationVariables = {} }
	}
}
addOutfitGroup("lw_spike_outfit_female_hair", lw_spike_outfit_female_hair)

local function lwSpikeResident(speciesTemplate, outfit)
	return Creature:new {
		customName = "Resident",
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

		templates = {speciesTemplate},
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

CreatureTemplates:addCreatureTemplate(lwSpikeResident("object/mobile/human_male.iff", "lw_spike_outfit_male_hair"), "lw_spike_human_male")
CreatureTemplates:addCreatureTemplate(lwSpikeResident("object/mobile/human_male.iff", "lw_spike_outfit_male_bald"), "lw_spike_bald_male")
CreatureTemplates:addCreatureTemplate(lwSpikeResident("object/mobile/human_female.iff", "lw_spike_outfit_female_hair"), "lw_spike_human_female")
