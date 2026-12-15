--Dancer Buffer
includeFile("../custom_scripts/mobile/conversations/handlers/dancer_buffer_conv_handler.lua")
includeFile("../custom_scripts/screenplays/events/dancer_buffer_maintenance.lua")
includeFile("../custom_scripts/screenplays/events/dancer_buffer_spawns.lua")

--Musician Buffer
includeFile("../custom_scripts/mobile/conversations/handlers/musician_buffer_conv_handler.lua")
includeFile("../custom_scripts/screenplays/events/musician_buffer_performance.lua")
includeFile("../custom_scripts/screenplays/events/musician_buffer_music_maintenance.lua")
includeFile("../custom_scripts/screenplays/events/musician_buffer_spawns.lua")

--Doctor Droid
includeFile("../custom_scripts/mobile/conversations/handlers/doctor_droid_conv_handler.lua")
includeFile("../custom_scripts/screenplays/events/doctor_droid_spawns.lua")

--Custom Vendors Structure
includeFile("../custom_scripts/screenplays/convos/structure_deed_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/structure_deed_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/vehicle_deed_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/vehicle_deed_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/starship_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/starship_vendor.lua")
includeFile("../custom_scripts/screenplays/solo_turret_seat_menu_component.lua") -- Solo (goal 7, nge_ships_pob)
includeFile("../custom_scripts/screenplays/convos/crafting_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/crafting_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/consumables_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/consumables_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/decor_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/decor_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/veteran_reward_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/veteran_reward_vendor.lua")
includeFile("../custom_scripts/screenplays/convos/weapon_armor_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/weapon_armor_vendor.lua")

--Droid Vendor
includeFile("../custom_scripts/screenplays/convos/droid_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/droid_vendor.lua")

--Jawa Buyer
includeFile("../custom_scripts/screenplays/convos/jawa_buyer_conv_handler.lua")
includeFile("../custom_scripts/screenplays/jawa_buyer.lua")

--Jawa Black Market Vendor
includeFile("../custom_scripts/screenplays/convos/jawa_black_market_vendor_conv_handler.lua")
includeFile("../custom_scripts/screenplays/jawa_black_market_vendor.lua")

--Jawa Market Startup Spawner

--Jawa Market Startup Spawner
includeFile("../custom_scripts/screenplays/jawa_market_spawner.lua")

-- World events (GOALS.md goal 8): runs event files from custom_scripts/world_events/defs, driven by the DevKit
includeFile("../custom_scripts/world_events/world_event_runner.lua")

-- Living World (docs/living-world/LAYER-1-SPEC.md). The phase A spike is replaced by the director (phase B).
--includeFile("../custom_scripts/living_world/spike/lw_spike.lua")
includeFile("../custom_scripts/living_world/director.lua")

-- Galactic Guide (GOALS.md goal 20, docs/guide/GUIDE-SPEC.md): starport guide droids; pages in guide/pages.lua
includeFile("../custom_scripts/guide/pages.lua")
includeFile("../custom_scripts/guide/guide_conv_handler.lua")
includeFile("../custom_scripts/guide/guide.lua")

-- Kashyyyk and Mustafar (goal 7): travel services on planets without a starport building (docs/planets/MUSTAFAR.md)
includeFile("../custom_scripts/screenplays/planets/nge_planets_travel.lua")
includeFile("../custom_scripts/screenplays/planets/kashyyyk_instances.lua") -- Kashyyyk instance zones; idle while they are off
includeFile("../custom_scripts/screenplays/planets/nge_planets_towns.lua")

-- Solo supply contracts (G6)
includeFile("../custom_scripts/businesses/supply_contracts/config.lua")
includeFile("../custom_scripts/businesses/supply_contracts/core.lua")
includeFile("../custom_scripts/businesses/supply_contracts/ledger_file.lua")
includeFile("../custom_scripts/businesses/supply_contracts/supply_contracts.lua")
includeFile("../custom_scripts/businesses/supply_contracts/journal.lua")
includeFile("../custom_scripts/businesses/supply_contracts/buyer.lua")
includeFile("../custom_scripts/businesses/supply_contracts/board.lua")
includeFile("../custom_scripts/businesses/supply_contracts/steward.lua")
