
includeFile("conversations/space/default_ship_conv.lua")

-- Chassis Dealers
includeFile("conversations/space/chassis_dealer_conv.lua")

-- Space Stations
-- Per-hail clones supply the current postings and only valid actions.
function addStationJobScreens(template)
	for _, action in ipairs({"list", "local", "elite", "convoy", "cash", "cancel", "confirm", "track",
			"trades", "freight", "smuggle", "mine", "salvage", "unload", "keep"}) do
		template:addScreen(ConvoScreen:new {
			id = "station_job_" .. action, leftDialog = "", customDialogText = "Station dispatch",
			stopConversation = "false", options = {}
		})
	end
end

includeFile("conversations/space/spacestation_corellia.lua")
includeFile("conversations/space/spacestation_dantooine.lua")
includeFile("conversations/space/spacestation_dathomir.lua")
includeFile("conversations/space/spacestation_endor.lua")
includeFile("conversations/space/spacestation_imperial.lua")
includeFile("conversations/space/spacestation_lok.lua")
includeFile("conversations/space/spacestation_naboo.lua")
includeFile("conversations/space/spacestation_rebel.lua")
includeFile("conversations/space/spacestation_rori.lua")
includeFile("conversations/space/spacestation_talus.lua")
includeFile("conversations/space/spacestation_tatooine.lua")
includeFile("conversations/space/spacestation_yavin4.lua")

-- Coordinators

-- Neutral
includeFile("conversations/space/neutral/gil_burtin_convo.lua")

-- Rebel
includeFile("conversations/space/rebel/j_pai_brek_convo.lua")

-- Imperial
includeFile("conversations/space/imperial/imperial_broker_convo.lua")


-- Greeters

-- Theed
includeFile("conversations/space/greeters/kulton_woodle_convo.lua")
includeFile("conversations/space/greeters/j1_p0_convo.lua")

-- Mos Eisley
includeFile("conversations/space/greeters/vincie_kalhoon_convo.lua")
includeFile("conversations/space/greeters/mooch_davoney_convo.lua")
includeFile("conversations/space/greeters/guillo_parootchie_convo.lua")

-- Coronet
includeFile("conversations/space/greeters/io_tsomcren_convo.lua")
includeFile("conversations/space/greeters/ral_mundi_convo.lua")
includeFile("conversations/space/greeters/tarth_jaxx_convo.lua")

-- Mining Outpost, Dantooine
includeFile("conversations/space/greeters/rane_yarrow_convo.lua")
includeFile("conversations/space/greeters/fern_yarrow_convo.lua")
includeFile("conversations/space/greeters/kess_yarrow_convo.lua")

-- Neutral Pilot

-- Corsec Squadron
includeFile("conversations/space/neutral/corsec_squadron/rhea_convo.lua")
includeFile("conversations/space/neutral/corsec_squadron/rikkh_convo.lua")
includeFile("conversations/space/neutral/corsec_squadron/ramna_convo.lua")
includeFile("conversations/space/neutral/corsec_squadron/turoldine_convo.lua")

-- Smuggler Squadron
includeFile("conversations/space/neutral/smuggler_squadron/dravis_convo.lua")
includeFile("conversations/space/neutral/smuggler_squadron/beissa_convo.lua")
includeFile("conversations/space/neutral/smuggler_squadron/talon_karrde_pilot_convo.lua")

-- RSF Squadron
includeFile("conversations/space/neutral/rsf_squadron/dinge_convo.lua")
includeFile("conversations/space/neutral/rsf_squadron/kaydine_convo.lua")
includeFile("conversations/space/neutral/rsf_squadron/dulios_convo.lua")

-- Rebel Pilot

-- Crimson Phoenix Squadron
includeFile("conversations/space/rebel/crimson_phoenix_squadron/da_la_socuna_convo.lua")
includeFile("conversations/space/rebel/willham_burke_convo.lua")
--includeFile("conversations/space/rebel/crimson_phoenix_squadron/eker_convo.lua")
--includeFile("conversations/space/rebel/crimson_phoenix_squadron/socuna_convo.lua")
--includeFile("conversations/space/rebel/crimson_phoenix_squadron/ulvawop_convo.lua")
--includeFile("conversations/space/rebel/crimson_phoenix_squadron/ufwol_convo.lua")

-- Havoc Squadron (Arkon)
includeFile("conversations/space/rebel/havoc_squadron/kreezo_convo.lua")
includeFile("conversations/space/rebel/havoc_squadron/viopa_convo.lua")
includeFile("conversations/space/rebel/havoc_squadron/vrak_convo.lua")
includeFile("conversations/space/rebel/havoc_squadron/aqzow_convo.lua")
includeFile("conversations/space/rebel/havoc_squadron/arkon_convo.lua")

-- Vortex Squadron
includeFile("conversations/space/rebel/vortex_squadron/v3_fx_convo.lua")
--includeFile("conversations/space/rebel/vortex_squadron/evin_convo.lua")
--includeFile("conversations/space/rebel/vortex_squadron/ezkiel_convo.lua")
--includeFile("conversations/space/rebel/vortex_squadron/v3fx_convo.lua")
--includeFile("conversations/space/rebel/vortex_squadron/vrovel_convo.lua")

-- Imperial Pilot
includeFile("conversations/space/imperial/nial_declann_convo.lua")

-- Black Epsilon Squadron
includeFile("conversations/space/imperial/black_epsilon_squadron/hakassha_sireen_convo.lua")

-- Imperial Inquisition Squadron
includeFile("conversations/space/imperial/inquisition_squadron/barn_sinkko_convo.lua")
includeFile("conversations/space/imperial/inquisition_squadron/barlow_inquisition_convo.lua")

-- Storm Squadron
includeFile("conversations/space/imperial/storm_squadron/akal_colzet_convo.lua")
includeFile("conversations/space/imperial/storm_squadron/alozen_convo.lua")
includeFile("conversations/space/imperial/storm_squadron/kilnstrider_convo.lua")
