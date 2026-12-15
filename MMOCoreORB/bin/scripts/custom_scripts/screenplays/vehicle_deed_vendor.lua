VehicleDeedVendor = ScreenPlay:new {
	numberOfActs = 1
}

-- WARNING: These requested kit templates were not found locally and were not added to avoid unknown CRC errors: Vehicle Repair Kit

VehicleDeedVendor.categories = {
	{ name = "Landspeeders", items = {
		{ name = "Landspeeder AV21", template = "object/tangible/deed/vehicle_deed/landspeeder_av21_deed.iff", price = 5000 },
		{ name = "Landspeeder X31", template = "object/tangible/deed/vehicle_deed/landspeeder_x31_deed.iff", price = 5000 },
		{ name = "Landspeeder X34", template = "object/tangible/deed/vehicle_deed/landspeeder_x34_deed.iff", price = 5000 },
		{ name = "AB-1 Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_ab1_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "V-35 Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_v35_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "USV-5 Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_usv5_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Tantive IV Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_tantive4_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "A1 Deluxe Floater", template = "object/tangible/deed/vehicle_deed/a1_deluxe_floater_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Swamp Speeder", template = "object/tangible/deed/vehicle_deed/swamp_speeder_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Hover Lifter Speeder", template = "object/tangible/deed/vehicle_deed/hoverlifter_speeder.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Single-Pod Airspeeder", template = "object/tangible/deed/vehicle_deed/tcg_8_air_speeder_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "RIC-920 Rickshaw", template = "object/tangible/deed/vehicle_deed/speeder_ric_920_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Desert Skiff", template = "object/tangible/deed/vehicle_deed/landspeeder_desert_skiff_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "Lava Skiff", template = "object/tangible/deed/vehicle_deed/landspeeder_lava_skiff_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "XJ-2 Airspeeder (Organa)", template = "object/tangible/deed/vehicle_deed/vehicle_deed_organa_speeder.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "Advanced Tantive IV Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_tantive4_adv_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "RAM-1511 Transport", template = "object/tangible/deed/vehicle_deed/tcg_military_transport_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "USV-5 Modified Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_usv5_s02_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "XJ-6 Airspeeder", template = "object/tangible/deed/vehicle_deed/xj6_air_speeder_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "Koro-2 Exodrive Airspeeder", template = "object/tangible/deed/vehicle_deed/koro2_speeder_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "Senate Pod", template = "object/tangible/deed/vehicle_deed/senate_pod_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "Republic Gunship", template = "object/tangible/deed/vehicle_deed/tcg_republic_gunship_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
		{ name = "XP-38 Landspeeder", template = "object/tangible/deed/vehicle_deed/landspeeder_xp38_deed.iff", price = 1 }, -- nge_vehicles4 mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000
	} },
	{ name = "Bikes", items = {
		{ name = "Speederbike", template = "object/tangible/deed/vehicle_deed/speederbike_deed.iff", price = 7500 },
		{ name = "Speederbike Flash", template = "object/tangible/deed/vehicle_deed/speederbike_flash_deed.iff", price = 7500 },
		{ name = "Speederbike Swoop", template = "object/tangible/deed/vehicle_deed/speederbike_swoop_deed.iff", price = 7500 },
		{ name = "BARC Speeder", template = "object/tangible/deed/vehicle_deed/barc_speeder_deed.iff", price = 1 }, -- barc_speeder mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Imperial BARC Speeder", template = "object/tangible/deed/vehicle_deed/barc_speeder_imperial_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Rebel BARC Speeder", template = "object/tangible/deed/vehicle_deed/barc_speeder_rebel_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Light-Bending BARC Speeder", template = "object/tangible/deed/vehicle_deed/light_bending_barc_deed.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Flare-S Swoop", template = "object/tangible/deed/vehicle_deed/flare_s_swoop.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Sith Speeder", template = "object/tangible/deed/vehicle_deed/vehicle_deed_sith_speeder.iff", price = 1 }, -- nge_speeders mod (goal 7); TEST PRICE (owner, 2026-12-07): 5000 landspeeders / 7500 bikes
		{ name = "Tsmeu-6 Wheel Bike", template = "object/tangible/deed/vehicle_deed/grievous_wheel_bike_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Ord Pedrovia Podracer", template = "object/tangible/deed/vehicle_deed/pod_racer_one_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "GPE-3130 Podracer", template = "object/tangible/deed/vehicle_deed/pod_racer_two_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Anakin's Podracer", template = "object/tangible/deed/vehicle_deed/podracer_anakin_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Air-2 Racing Swoop", template = "object/tangible/deed/vehicle_deed/air2_swoop_speeder_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Geonosian Speeder", template = "object/tangible/deed/vehicle_deed/geonosian_speeder_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Advanced STAP-1", template = "object/tangible/deed/vehicle_deed/stap_speeder_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "FG 8T8 Podracer", template = "object/tangible/deed/vehicle_deed/fg_8t8_podracer_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "BT310 Podracer", template = "object/tangible/deed/vehicle_deed/pod_racer_balta_podracer_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "IPG-X1131 Longtail Podracer", template = "object/tangible/deed/vehicle_deed/pod_racer_ipg_longtail_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Light-Bending Podracer", template = "object/tangible/deed/vehicle_deed/pod_racer_light_bending_deed.iff", price = 1 }, -- nge_vehicles4 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
	} },
	{ name = "Jetpack", items = {
		{ name = "Jetpack", template = "object/tangible/deed/vehicle_deed/jetpack_deed.iff", price = 1000000 },
		{ name = "HK-47 Jetpack", template = "object/tangible/deed/vehicle_deed/tcg_hk47_jetpack_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 1000000
		{ name = "Merr-Sonn JT-12 Jetpack", template = "object/tangible/deed/vehicle_deed/tcg_merr_sonn_jt12_jetpack_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 1000000
	} },
	{ name = "Walkers & Novelty", items = {
		{ name = "T-47 Snowspeeder", template = "object/tangible/deed/vehicle_deed/snowspeeder_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "AT-PT Walker", template = "object/tangible/deed/vehicle_deed/tcg_at_pt_walker.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "AT-XT", template = "object/tangible/deed/vehicle_deed/walker_at_xt.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Hover Chair", template = "object/tangible/deed/vehicle_deed/hover_chair_deed.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Mechno Chair", template = "object/tangible/deed/vehicle_deed/vehicle_deed_mechno_chair.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Basilisk War Droid", template = "object/tangible/deed/vehicle_deed/basilisk_war_droid.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Mustafar Panning Droid", template = "object/tangible/deed/vehicle_deed/mustafar_panning_droid.iff", price = 1 }, -- nge_vehicles mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "AT-RT (Camo)", template = "object/tangible/deed/vehicle_deed/walker_at_rt_camo_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "AT-ST", template = "object/tangible/deed/vehicle_deed/walker_at_st_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
		{ name = "Hoth AT-ST", template = "object/tangible/deed/vehicle_deed/hoth_at_st_deed.iff", price = 1 }, -- nge_vehicles3 mod (goal 7); TEST PRICE (owner, 2026-12-07): 7500
	} },
	{ name = "Creature Mounts", items = {
		{ name = "Bolotaur", template = "object/tangible/deed/vehicle_deed/bolotaur_mount_deed.iff", price = 1 }, -- nge_mounts mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Varactyl", template = "object/tangible/deed/vehicle_deed/varactyl_mount_deed.iff", price = 1 }, -- nge_mounts mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Kashyyyk Bantha", template = "object/tangible/deed/vehicle_deed/kashyyyk_bantha_mount_deed.iff", price = 1 }, -- nge_mounts mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Armored Bantha", template = "object/tangible/deed/vehicle_deed/armored_bantha_mount_deed.iff", price = 1 }, -- nge_tcg_rewards mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Toxic Peko-Peko", template = "object/tangible/deed/vehicle_deed/peko_peko_mount_deed.iff", price = 1 }, -- nge_tcg_rewards mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Gualaar", template = "object/tangible/deed/vehicle_deed/gualaar_mount_deed.iff", price = 1 }, -- nge_tcg_rewards mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Armored Tauntaun", template = "object/tangible/deed/vehicle_deed/armored_tauntaun_mount_deed.iff", price = 1 }, -- nge_tcg_mounts2 mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
		{ name = "Armored Varactyl", template = "object/tangible/deed/vehicle_deed/armored_varactyl_mount_deed.iff", price = 1 }, -- nge_tcg_mounts2 mod (goal 7); TEST PRICE (owner, 2026-12-07): 10000
	} },
	{ name = "Vehicle Kits", items = {
		{ name = "Vehicle Customization Kit", template = "object/tangible/item/vehicle_customization.iff", price = 2500 },
	} },
}

registerScreenPlay("VehicleDeedVendor", true)

function VehicleDeedVendor:start()
end

function VehicleDeedVendor:openCategoryMenu(pPlayer, pNpc)
	if (pPlayer == nil) then
		return
	end

	local sui = SuiListBox.new("VehicleDeedVendor", "handleCategorySelection")
	sui.setTargetNetworkId(SceneObject(pNpc):getObjectID())
	sui.setTitle("Vehicle Dealer")
	sui.setPrompt("Choose a vehicle category. Landspeeders cost 5000 credits, bikes cost 7500 credits, jetpacks cost 1000000 credits, and kits cost 2500 credits.")

	for i = 1, #self.categories, 1 do
		-- Use zero-based values because this Core3 SUI behaves zero-based.
		sui.add(self.categories[i].name, tostring(i - 1))
	end

	sui.sendTo(pPlayer)
end

function VehicleDeedVendor:handleCategorySelection(pPlayer, pSui, eventIndex, args)
	if (pPlayer == nil or args == nil or args == "") then
		return
	end

	local selectedIndex = tonumber(args)

	if (selectedIndex == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle category selection.")
		return
	end

	local categoryIndex = selectedIndex + 1

	if (self.categories[categoryIndex] == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle category.")
		return
	end

	self:openItemMenu(pPlayer, categoryIndex)
end

function VehicleDeedVendor:openItemMenu(pPlayer, categoryIndex)
	if (pPlayer == nil) then
		return
	end

	local category = self.categories[categoryIndex]

	if (category == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle category.")
		return
	end

	writeData(SceneObject(pPlayer):getObjectID() .. ":vehicleDeedVendorCategory", categoryIndex)

	local sui = SuiListBox.new("VehicleDeedVendor", "handleItemSelection")
	sui.setTitle(category.name)
	sui.setPrompt("Select an item to buy. Prices are shown beside each item.")

	for i = 1, #category.items, 1 do
		local item = category.items[i]
		-- Use zero-based values to match the category menu.
		sui.add(item.name .. " - " .. item.price .. " credits", tostring(i - 1))
	end

	sui.sendTo(pPlayer)
end

function VehicleDeedVendor:handleItemSelection(pPlayer, pSui, eventIndex, args)
	if (pPlayer == nil or args == nil or args == "") then
		return
	end

	local categoryIndex = readData(SceneObject(pPlayer):getObjectID() .. ":vehicleDeedVendorCategory")
	deleteData(SceneObject(pPlayer):getObjectID() .. ":vehicleDeedVendorCategory")

	if (categoryIndex == nil or categoryIndex == 0 or self.categories[categoryIndex] == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle category.")
		return
	end

	local selectedIndex = tonumber(args)

	if (selectedIndex == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle item selection.")
		return
	end

	local itemIndex = selectedIndex + 1
	local category = self.categories[categoryIndex]

	if (category.items[itemIndex] == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Invalid vehicle item.")
		return
	end

	self:buyItem(pPlayer, category.items[itemIndex])
end

function VehicleDeedVendor:buyItem(pPlayer, item)
	if (pPlayer == nil or item == nil) then
		return
	end

	local pInventory = SceneObject(pPlayer):getSlottedObject("inventory")

	if (pInventory == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Unable to locate your inventory.")
		return
	end

	if (SceneObject(pInventory):isContainerFullRecursive()) then
		CreatureObject(pPlayer):sendSystemMessage("Your inventory is full.")
		return
	end

	local price = item.price or 0

	if (CreatureObject(pPlayer):getCashCredits() < price) then
		CreatureObject(pPlayer):sendSystemMessage("You need " .. price .. " credits to buy this item.")
		return
	end

	local pItem = giveItem(pInventory, item.template, -1, true)

	if (pItem == nil) then
		CreatureObject(pPlayer):sendSystemMessage("Unable to create item: " .. item.template)
		return
	end

	CreatureObject(pPlayer):subtractCashCredits(price)
	CreatureObject(pPlayer):sendSystemMessage("Purchased: " .. item.name .. " for " .. price .. " credits.")
end
