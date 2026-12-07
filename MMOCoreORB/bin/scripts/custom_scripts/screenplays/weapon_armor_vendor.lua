WeaponArmorVendor = ScreenPlay:new { numberOfActs = 1 }

-- Categories and items
WeaponArmorVendor.categories = {
{ name = "Weapons Tier 1", items = {
    { name = "Cdef Carbine", template = "object/weapon/ranged/carbine/carbine_cdef.iff", price = 1000 },
    { name = "Corsec Cdef Carbine", template = "object/weapon/ranged/carbine/carbine_cdef_corsec.iff", price = 1000 },
    { name = "Cdef Pistol", template = "object/weapon/ranged/pistol/pistol_cdef.iff", price = 1000 },
    { name = "Corsec Cdef Pistol", template = "object/weapon/ranged/pistol/pistol_cdef_corsec.iff", price = 1000 },
    { name = "CDEF Rifle", template = "object/weapon/ranged/rifle/rifle_cdef.iff", price = 1000 },
    { name = "D18 Pistol", template = "object/weapon/ranged/pistol/pistol_d18.iff", price = 1000 },
    { name = "DH17 Carbine", template = "object/weapon/ranged/carbine/carbine_dh17.iff", price = 1000 },
    { name = "DLT20 Rifle", template = "object/weapon/ranged/rifle/rifle_dlt20.iff", price = 1000 },
    { name = "Stone Knife", template = "object/weapon/melee/knife/knife_stone.iff", price = 1000 },
    { name = "Survival Knife", template = "object/weapon/melee/knife/knife_survival.iff", price = 1000 },
    { name = "Wooden Staff", template = "object/weapon/melee/polearm/lance_staff_wood_s1.iff", price = 1000 },
    { name = "Heavy Axe", template = "object/weapon/melee/axe/axe_vibroaxe.iff", price = 1000 },
} },

{ name = "Weapons Tier 2", items = {
    { name = "Curved Sword", template = "object/weapon/melee/sword/sword_curved_nyax.iff", price = 5000 },
    { name = "Sword", template = "object/weapon/melee/sword/sword_01.iff", price = 5000 },
    { name = "Gaderiffi Baton", template = "object/weapon/melee/baton/baton_gaderiffi.iff", price = 5000 },
    { name = "Two-Handed Axe", template = "object/weapon/melee/2h_sword/2h_sword_battleaxe.iff", price = 5000 },
    { name = "Metal Staff", template = "object/weapon/melee/polearm/lance_staff_metal.iff", price = 5000 },
    { name = "Reinforced Combat Staff", template = "object/weapon/melee/polearm/lance_staff_metal.iff", price = 5000 },
    { name = "DLTa20 Rifle", template = "object/weapon/ranged/rifle/rifle_dlta20.iff", price = 5000 },
    { name = "DL44 Metal Pistol", template = "object/weapon/ranged/pistol/pistol_dl44_metal.iff", price = 5000 },
    { name = "DL44 Pistol", template = "object/weapon/ranged/pistol/pistol_dl44.iff", price = 5000 },
    { name = "DH17 Subnose Carbine", template = "object/weapon/ranged/carbine/carbine_dh17_subnose.iff", price = 5000 },
} },

{ name = "Weapons Tier 3", items = {
    { name = "Laser Rifle", template = "object/weapon/ranged/rifle/rifle_laser.iff", price = 10000 },
    { name = "SG82 Rifle", template = "object/weapon/ranged/rifle/rifle_sg82.iff", price = 10000 },
    { name = "DH17 Pistol", template = "object/weapon/ranged/pistol/pistol_dh17.iff", price = 10000 },
    { name = "Scout Blaster", template = "object/weapon/ranged/carbine/carbine_scout.iff", price = 10000 },
    { name = "E11 Carbine", template = "object/weapon/ranged/carbine/carbine_e11.iff", price = 10000 },
    { name = "Vibroblade", template = "object/weapon/melee/knife/knife_vibroblade.iff", price = 10000 },
    { name = "Two-Handed Curved Sword", template = "object/weapon/melee/2h_sword/2h_sword_katana.iff", price = 10000 },
    { name = "Vibrolance", template = "object/weapon/melee/polearm/lance_vibrolance.iff", price = 10000 },
} },

    { name = "Bone Armor", items = {
        { name = "Helmet", template = "object/tangible/wearables/armor/bone/armor_bone_s01_helmet.iff", price = 1000 },
        { name = "Chest Plate", template = "object/tangible/wearables/armor/bone/armor_bone_s01_chest_plate.iff", price = 1000 },
        { name = "Gloves", template = "object/tangible/wearables/armor/bone/armor_bone_s01_gloves.iff", price = 1000 },
        { name = "Leggings", template = "object/tangible/wearables/armor/bone/armor_bone_s01_leggings.iff", price = 1000 },
        { name = "Bicep L", template = "object/tangible/wearables/armor/bone/armor_bone_s01_bicep_l.iff", price = 1000 },
        { name = "Bicep R", template = "object/tangible/wearables/armor/bone/armor_bone_s01_bicep_r.iff", price = 1000 },
        { name = "Bracer L", template = "object/tangible/wearables/armor/bone/armor_bone_s01_bracer_l.iff", price = 1000 },
        { name = "Bracer R", template = "object/tangible/wearables/armor/bone/armor_bone_s01_bracer_r.iff", price = 1000 },
        { name = "Boots", template = "object/tangible/wearables/armor/bone/armor_bone_s01_boots.iff", price = 1000 },
    } },

    { name = "Chitin Armor", items = {
        { name = "Helmet", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_helmet.iff", price = 1000 },
        { name = "Chest Plate", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_chest_plate.iff", price = 1000 },
        { name = "Gloves", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_gloves.iff", price = 1000 },
        { name = "Leggings", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_leggings.iff", price = 1000 },
        { name = "Bicep L", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_bicep_l.iff", price = 1000 },
        { name = "Bicep R", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_bicep_r.iff", price = 1000 },
        { name = "Bracer L", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_bracer_l.iff", price = 1000 },
        { name = "Bracer R", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_bracer_r.iff", price = 1000 },
        { name = "Boots", template = "object/tangible/wearables/armor/chitin/armor_chitin_s01_boots.iff", price = 1000 },
    } },
    -- Solo (goal 7, nge_weapons mod): CU/NGE weapons from SWG Source with pre-CU stats (MTG's Core3 bodies, or a
    -- stock weapon of the same kind). Needs nge_weapons.tre and the mod's server Lua. Priced by max damage
    -- (<=200: 10k, <=400: 25k, more: 50k); lightsabers 100k and still need Jedi skills to use. Prices are the owner's.
    { name = "NGE Lightsabers", items = {
        { name = "Double-Bladed Darth Phobos Lightsaber", template = "object/weapon/melee/polearm/crafted_saber/sword_lightsaber_polearm_pvp_bf.iff", price = 100000 },
        { name = "Double-Bladed Fifth Generation Darth Phobos Lightsaber", template = "object/weapon/melee/polearm/crafted_saber/sword_lightsaber_polearm_pvp_bf_gen5.iff", price = 100000 },
        { name = "Fifth Generation Lightsaber", template = "object/weapon/melee/sword/sword_lightsaber_adeen.iff", price = 100000 },
        { name = "Fifth Generation Lightsaber 2", template = "object/weapon/melee/sword/sword_lightsaber_umakk.iff", price = 100000 },
        { name = "Fifth Generation One Handed Darth Sidious Lightsaber", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_gcw_s01_gen5.iff", price = 100000 },
        { name = "Fifth Generation Sith-Saber", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_pvp_bf_gen5.iff", price = 100000 },
        { name = "Fifth Generation Two Handed Darth Sidious Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_gcw_s01_gen5.iff", price = 100000 },
        { name = "First Generation Lightsaber", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_gen1_s02.iff", price = 100000 },
        { name = "Fourth Generation Darth Sidious Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_gcw_s01_gen4.iff", price = 100000 },
        { name = "Fourth Generation Darth Sidious Lightsaber 2", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_gcw_s01_gen4.iff", price = 100000 },
        { name = "Jinsu Razor", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_mandalorian.iff", price = 100000 },
        { name = "Juyo Saberstaff", template = "object/weapon/melee/polearm/crafted_saber/sword_lightsaber_polearm_gen4_heroic.iff", price = 100000 },
        { name = "Juyo Saberstaff 2", template = "object/weapon/melee/polearm/crafted_saber/sword_lightsaber_polearm_gen4_heroic_s02.iff", price = 100000 },
        { name = "Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_gen5_eow.iff", price = 100000 },
        { name = "Lightsaber 2", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_gen5_sith.iff", price = 100000 },
        { name = "Lightsaber 3", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_ranged_donotuse_s01.iff", price = 100000 },
        { name = "Lightsaber 4", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_ranged_donotuse_s02.iff", price = 100000 },
        { name = "Old Republic One-Handed Lightsaber", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_gen4_must.iff", price = 100000 },
        { name = "Old Republic Two-Handed Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_gen4_must.iff", price = 100000 },
        { name = "Sith-Saber", template = "object/weapon/melee/sword/crafted_saber/sword_lightsaber_one_handed_pvp_bf.iff", price = 100000 },
        { name = "Sword Lightsaber One Handed GEN1", template = "object/weapon/melee/sword/crafted_saber/generic_sword_lightsaber_one_handed_gen1.iff", price = 100000 },
        { name = "Sword Lightsaber Training", template = "object/weapon/melee/sword/crafted_saber/generic_sword_lightsaber_training.iff", price = 100000 },
        { name = "Two-Handed Fifth Generation Mysterious Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_pvp_bf_gen5.iff", price = 100000 },
        { name = "Two-Handed Mysterious Lightsaber", template = "object/weapon/melee/2h_sword/crafted_saber/sword_lightsaber_two_handed_pvp_bf.iff", price = 100000 },
    } },
    { name = "NGE Heavy Weapons", items = {
        { name = "Acid Stream Launcher", template = "object/weapon/ranged/heavy/quest_heavy_acid_beam.iff", price = 50000 },
        { name = "Blackscale Acid Launcher", template = "object/weapon/ranged/heavy/heavy_avatar_acid_beam.iff", price = 50000 },
        { name = "C-M Frag Storm Heavy Shotgun", template = "object/weapon/ranged/heavy/heavy_rebel.iff", price = 50000 },
        { name = "CC-V 'Legion' Cryo Projector", template = "object/weapon/ranged/heavy/heavy_carbonite_rifle.iff", price = 25000 },
        { name = "CR-1 Blast Cannon", template = "object/weapon/ranged/heavy/heavy_cr1_blast_cannon.iff", price = 50000 },
        { name = "Corellian Destroyer", template = "object/weapon/ranged/heavy/ep3_loot_corellian.iff", price = 25000 },
        { name = "Crusader M-XX Heavy Rifle", template = "object/weapon/ranged/heavy/heavy_mandalorian.iff", price = 25000 },
        { name = "Generic Lava Cannon", template = "object/weapon/ranged/heavy/som_lava_cannon_generic.iff", price = 25000 },
        { name = "Generic Republic Flamer", template = "object/weapon/ranged/heavy/som_republic_flamer_generic.iff", price = 50000 },
        { name = "Heavy Acid Beam", template = "object/weapon/ranged/heavy/heavy_acid_beam_static.iff", price = 50000 },
        { name = "Heavy Lighting Beam", template = "object/weapon/ranged/heavy/heavy_lightning_beam_static.iff", price = 25000 },
        { name = "Heavy Particle Beam Cannon", template = "object/weapon/ranged/heavy/quest_heavy_particle_beam.iff", price = 25000 },
        { name = "Heavy PvP", template = "object/weapon/ranged/heavy/heavy_pvp.iff", price = 50000 },
        { name = "Heavy Republic Flame Thrower", template = "object/weapon/ranged/heavy/som_republic_flamer.iff", price = 50000 },
        { name = "Lava Cannon", template = "object/weapon/ranged/heavy/som_lava_cannon.iff", price = 25000 },
        { name = "Pulse Cannon", template = "object/weapon/ranged/heavy/heavy_pulse_cannon.iff", price = 25000 },
        { name = "Rocket Launcher", template = "object/weapon/ranged/heavy/heavy_rocket_launcher_generic.iff", price = 50000 },
        { name = "The Void", template = "object/weapon/ranged/heavy/ep3_loot_void.iff", price = 25000 },
    } },
    { name = "NGE Pistols", items = {
        { name = "A Legendary FWG5 Pistol", template = "object/weapon/ranged/pistol/pistol_fwg5_legendary.iff", price = 10000 },
        { name = "Alliance Disruptor", template = "object/weapon/ranged/pistol/pistol_alliance_disruptor.iff", price = 10000 },
        { name = "Alliance Disruptor 2", template = "object/weapon/ranged/pistol/pistol_alliance_disruptor_generic.iff", price = 10000 },
        { name = "Blackhand Annihilator", template = "object/weapon/ranged/pistol/ep3_loot_blackhand.iff", price = 10000 },
        { name = "C-10 'Dragoneye Reaper'", template = "object/weapon/ranged/pistol/ep3_loot_dragoneye.iff", price = 10000 },
        { name = "C-M 'Dead Bolt' Pistol", template = "object/weapon/ranged/pistol/pistol_rebel.iff", price = 10000 },
        { name = "Crusader M-XII Pistol", template = "object/weapon/ranged/pistol/pistol_mandalorian.iff", price = 10000 },
        { name = "D-18 Pistol", template = "object/weapon/ranged/pistol/pistol_d18_npe.iff", price = 10000 },
        { name = "DD6 Pistol", template = "object/weapon/ranged/pistol/pistol_dd6.iff", price = 10000 },
        { name = "DE-10", template = "object/weapon/ranged/pistol/pistol_de_10_generic.iff", price = 10000 },
        { name = "DH-18a Pistol Prototype", template = "object/weapon/ranged/pistol/pistol_dh18a_gcw.iff", price = 10000 },
        { name = "DL 44 Metal", template = "object/weapon/ranged/pistol/pistol_dl44_metal_static.iff", price = 10000 },
        { name = "DL 44 Metal Pistol", template = "object/weapon/ranged/pistol/pistol_dl44_metal_light.iff", price = 10000 },
        { name = "DL-T Heavy Blaster Pistol", template = "object/weapon/ranged/pistol/pistol_heroic_exar.iff", price = 10000 },
        { name = "DL44 'Dosh Special' Pistol", template = "object/weapon/ranged/pistol/pistol_avatar_trando_special.iff", price = 10000 },
        { name = "Death-Hammer Pistol", template = "object/weapon/ranged/pistol/pistol_deathhammer.iff", price = 10000 },
        { name = "Deathrain D-50", template = "object/weapon/ranged/pistol/ep3_loot_deathrain.iff", price = 10000 },
        { name = "Disruptor Pistol", template = "object/weapon/ranged/pistol/som_disruptor_pistol.iff", price = 10000 },
        { name = "Enforcer's Striker", template = "object/weapon/ranged/pistol/event_pistol_striker_enforcer.iff", price = 10000 },
        { name = "Flechette Pistol", template = "object/weapon/ranged/pistol/pistol_flechette_generic.iff", price = 10000 },
        { name = "Formal Imperial Navy Pistol", template = "object/weapon/ranged/pistol/pistol_quest_imperial_navy_formal.iff", price = 10000 },
        { name = "Generic Disruptor Pistol", template = "object/weapon/ranged/pistol/som_disruptor_pistol_generic.iff", price = 10000 },
        { name = "Generic Ion Relic Pistol", template = "object/weapon/ranged/pistol/som_ion_relic_pistol_generic.iff", price = 10000 },
        { name = "Green Bolt Pistol", template = "object/weapon/ranged/pistol/pistol_green_bolt.iff", price = 10000 },
        { name = "Intimidator", template = "object/weapon/ranged/pistol/pistol_intimidator_generic.iff", price = 10000 },
        { name = "Intimidator Pistol", template = "object/weapon/ranged/pistol/pistol_intimidator.iff", price = 10000 },
        { name = "Ion Relic Pistol", template = "object/weapon/ranged/pistol/som_ion_relic_pistol.iff", price = 10000 },
        { name = "Ion Stunner Pistol", template = "object/weapon/ranged/pistol/ep3/pistol_ion_stunner.iff", price = 10000 },
        { name = "Jawa Ion Pistol", template = "object/weapon/ranged/pistol/pistol_jawa.iff", price = 10000 },
        { name = "KYD 21", template = "object/weapon/ranged/pistol/pistol_kyd21_generic.iff", price = 10000 },
        { name = "KYD21 Pistol", template = "object/weapon/ranged/pistol/ep3/pistol_kyd21.iff", price = 10000 },
        { name = "Kashyyyk Stalker Pistol", template = "object/weapon/ranged/pistol/ep3/pistol_wookiee_bowcaster.iff", price = 10000 },
        { name = "Launcher Pistol", template = "object/weapon/ranged/pistol/quest_pistol_launcher.iff", price = 10000 },
        { name = "Liquidsilver L7", template = "object/weapon/ranged/pistol/ep3_loot_liquidsilver.iff", price = 10000 },
        { name = "NPE CDEF Pistol", template = "object/weapon/ranged/pistol/pistol_cdef_npe.iff", price = 10000 },
        { name = "P-8 Lamprey Pistol", template = "object/weapon/ranged/pistol/pistol_heroic_sd.iff", price = 10000 },
        { name = "Perfectly-Calibrated Pistol", template = "object/weapon/ranged/pistol/ep3_loot_calibrated.iff", price = 10000 },
        { name = "Pistol DH17", template = "object/weapon/ranged/pistol/pistol_dh17_generic.iff", price = 10000 },
        { name = "Pistol Launcher", template = "object/weapon/ranged/pistol/pistol_launcher_generic.iff", price = 10000 },
        { name = "Pistol Launcher Elite", template = "object/weapon/ranged/pistol/pistol_launcher_elite.iff", price = 10000 },
        { name = "Pistol Launcher Medium", template = "object/weapon/ranged/pistol/pistol_launcher_medium.iff", price = 10000 },
        { name = "Pistol Launcher Targeting", template = "object/weapon/ranged/pistol/pistol_launcher_targeting.iff", price = 10000 },
        { name = "Pistol PvP", template = "object/weapon/ranged/pistol/pistol_pvp.iff", price = 10000 },
        { name = "Quicktrigger Countermand", template = "object/weapon/ranged/pistol/ep3_loot_quicktrigger.iff", price = 10000 },
        { name = "Red Hydra Z-5", template = "object/weapon/ranged/pistol/ep3_loot_hydra.iff", price = 10000 },
        { name = "Renegade", template = "object/weapon/ranged/pistol/pistol_renegade_generic.iff", price = 10000 },
        { name = "Renegade Pistol", template = "object/weapon/ranged/pistol/pistol_renegade.iff", price = 10000 },
        { name = "Republic Blaster", template = "object/weapon/ranged/pistol/quest_pistol_republic_blaster.iff", price = 10000 },
        { name = "Rhiss Mark-20", template = "object/weapon/ranged/pistol/ep3_loot_rhiss.iff", price = 10000 },
        { name = "Scatter", template = "object/weapon/ranged/pistol/pistol_scatter_generic.iff", price = 10000 },
        { name = "Scatter Pistol", template = "object/weapon/ranged/pistol/pistol_scatter_light.iff", price = 10000 },
        { name = "Scout Blaster", template = "object/weapon/ranged/pistol/pistol_scout_blaster_npe.iff", price = 10000 },
        { name = "Scout Blaster 2", template = "object/weapon/ranged/pistol/pistol_scout_blaster_static.iff", price = 10000 },
        { name = "Striker Pistol", template = "object/weapon/ranged/pistol/pistol_striker_static.iff", price = 10000 },
        { name = "Tchotchee Pistol", template = "object/weapon/ranged/pistol/pistol_flare.iff", price = 10000 },
        { name = "The Black Falcon", template = "object/weapon/ranged/pistol/ep3_loot_blackfalcon.iff", price = 10000 },
        { name = "The Silencer", template = "object/weapon/ranged/pistol/ep3_loot_silencer.iff", price = 10000 },
        { name = "Trandoshan Suppressor Pistol", template = "object/weapon/ranged/pistol/ep3/pistol_trando_suppressor.iff", price = 10000 },
        { name = "UR-G8 Pistol", template = "object/weapon/ranged/pistol/ep3/pistol_wookiee.iff", price = 10000 },
        { name = "Vexa Flechette Pistol", template = "object/weapon/ranged/pistol/pistol_flechette.iff", price = 10000 },
        { name = "WESTAR-34 Blaster Pistol", template = "object/weapon/ranged/pistol/pistol_westar_34.iff", price = 10000 },
    } },
    { name = "NGE Carbines", items = {
        { name = "'Whistler' Modified Carbine", template = "object/weapon/ranged/carbine/carbine_heroic_sd.iff", price = 25000 },
        { name = "A Legendary E5 Carbine", template = "object/weapon/ranged/carbine/carbine_e5_legend.iff", price = 10000 },
        { name = "Alliance Needler Carbine", template = "object/weapon/ranged/carbine/carbine_alliance_needler.iff", price = 25000 },
        { name = "Blackscale 'Hall Sweeper' Carbine", template = "object/weapon/ranged/carbine/carbine_avatar_trando.iff", price = 10000 },
        { name = "Bola", template = "object/weapon/ranged/carbine/carbine_bothan_bola_generic.iff", price = 25000 },
        { name = "Bothan Bola Carbine", template = "object/weapon/ranged/carbine/carbine_bothan_bola.iff", price = 25000 },
        { name = "Carbine PvP", template = "object/weapon/ranged/carbine/carbine_pvp.iff", price = 10000 },
        { name = "Charric Carbine", template = "object/weapon/ranged/carbine/carbine_charric.iff", price = 10000 },
        { name = "Corestrike Rancor", template = "object/weapon/ranged/carbine/ep3_loot_corestrike.iff", price = 10000 },
        { name = "Crusader M-XIII Carbine", template = "object/weapon/ranged/carbine/carbine_mandalorian.iff", price = 10000 },
        { name = "Czerka Dart Carbine", template = "object/weapon/ranged/carbine/carbine_czerka_dart.iff", price = 25000 },
        { name = "DC15 Carbine", template = "object/weapon/ranged/carbine/ep3/carbine_dc15.iff", price = 10000 },
        { name = "DH17 Carbine NPE", template = "object/weapon/ranged/carbine/carbine_dh17_black_npe.iff", price = 10000 },
        { name = "E11 Carbine", template = "object/weapon/ranged/carbine/carbine_e11_static.iff", price = 10000 },
        { name = "E11 Carbine MarkII", template = "object/weapon/ranged/carbine/carbine_e11_mark2.iff", price = 10000 },
        { name = "E5 Carbine", template = "object/weapon/ranged/carbine/carbine_e5.iff", price = 10000 },
        { name = "EE3 Carbine", template = "object/weapon/ranged/carbine/carbine_ee3_static.iff", price = 10000 },
        { name = "Exemplar's Mark", template = "object/weapon/ranged/carbine/ep3_loot_mark.iff", price = 10000 },
        { name = "Firestar 10-K", template = "object/weapon/ranged/carbine/ep3_loot_firestar.iff", price = 10000 },
        { name = "Generic E5 Carbine", template = "object/weapon/ranged/carbine/carbine_e5_generic.iff", price = 10000 },
        { name = "Generic Republic Carbine", template = "object/weapon/ranged/carbine/som_carbine_republic_sfor_generic.iff", price = 10000 },
        { name = "Geo", template = "object/weapon/ranged/carbine/carbine_geo_generic.iff", price = 10000 },
        { name = "Grievance Striker", template = "object/weapon/ranged/carbine/ep3_loot_grievance.iff", price = 10000 },
        { name = "Hair-Trigger Carbine", template = "object/weapon/ranged/carbine/event_carbine_hairtrigger.iff", price = 10000 },
        { name = "Kalranoos Carbine", template = "object/weapon/ranged/carbine/carbine_geo.iff", price = 10000 },
        { name = "Laser Carbine", template = "object/weapon/ranged/carbine/carbine_laser_static.iff", price = 25000 },
        { name = "Massassi Guardian Carbine", template = "object/weapon/ranged/carbine/carbine_kun_massassi.iff", price = 10000 },
        { name = "Master Crafted EE3 Carbine", template = "object/weapon/ranged/carbine/carbine_bounty_ee3.iff", price = 10000 },
        { name = "Modified X1 Carbine", template = "object/weapon/ranged/carbine/ep3/carbine_wookiee_bowcaster.iff", price = 10000 },
        { name = "N'Gant-Zarvel 9118 Carbine", template = "object/weapon/ranged/carbine/carbine_pvp_ngant.iff", price = 10000 },
        { name = "NPE Carbine", template = "object/weapon/ranged/carbine/carbine_cdef_npe.iff", price = 10000 },
        { name = "Proton Carbine", template = "object/weapon/ranged/carbine/carbine_proton.iff", price = 25000 },
        { name = "Retribution", template = "object/weapon/ranged/carbine/ep3_loot_retribution.iff", price = 10000 },
        { name = "Rilctur Carbine", template = "object/weapon/ranged/carbine/ep3_loot_rilctur.iff", price = 10000 },
        { name = "Sfor Republic Carbine", template = "object/weapon/ranged/carbine/som_carbine_republic_sfor.iff", price = 10000 },
        { name = "Slug-thrower Carbine", template = "object/weapon/ranged/carbine/carbine_slug.iff", price = 25000 },
        { name = "SnubNose DH 17", template = "object/weapon/ranged/carbine/carbine_dh17_snubnose_npe.iff", price = 10000 },
        { name = "Special Ops Bola Carbine", template = "object/weapon/ranged/carbine/carbine_specops_bothan_carbine.iff", price = 10000 },
        { name = "Trandoshan Modified E5 Carbine", template = "object/weapon/ranged/carbine/carbine_avatar_trando_e5.iff", price = 10000 },
        { name = "Underslung Carbine", template = "object/weapon/ranged/carbine/carbine_underslung.iff", price = 10000 },
        { name = "Underslung Rotary Carbine", template = "object/weapon/ranged/carbine/carbine_rotary_underslung.iff", price = 10000 },
        { name = "Wook Carbine", template = "object/weapon/ranged/carbine/ep3/carbine_wookiee_bowcaster_generic.iff", price = 10000 },
    } },
    { name = "NGE Rifles", items = {
        { name = "A BWDL19 Rifle", template = "object/weapon/ranged/rifle/rifle_deathtroopers.iff", price = 25000 },
        { name = "A Legendary T21 Rifle", template = "object/weapon/ranged/rifle/rifle_t21_legendary.iff", price = 25000 },
        { name = "A280 Blaster Rifle", template = "object/weapon/ranged/rifle/rifle_a280.iff", price = 25000 },
        { name = "Assault Bowcaster", template = "object/weapon/ranged/rifle/rifle_bowcaster_heavy.iff", price = 10000 },
        { name = "C-M 'Reaper' Sniper Rifle", template = "object/weapon/ranged/rifle/rifle_rebel.iff", price = 10000 },
        { name = "Covert Retaliation", template = "object/weapon/ranged/rifle/ep3_loot_retaliation.iff", price = 25000 },
        { name = "Crusader M-XIV Rifle", template = "object/weapon/ranged/rifle/rifle_mandalorian.iff", price = 10000 },
        { name = "DC15 Rifle", template = "object/weapon/ranged/rifle/ep3/rifle_dc15.iff", price = 25000 },
        { name = "DC15 Rifle 2", template = "object/weapon/ranged/rifle/rifle_bounty_dc15.iff", price = 25000 },
        { name = "DP-23 Rifle", template = "object/weapon/ranged/rifle/som_rifle_dp23.iff", price = 10000 },
        { name = "Darksting Assassin", template = "object/weapon/ranged/rifle/ep3_loot_darksting.iff", price = 10000 },
        { name = "Dawnsorrow Rifle", template = "object/weapon/ranged/rifle/ep3_loot_dawnsorrow.iff", price = 10000 },
        { name = "Disruptor Rifle", template = "object/weapon/ranged/rifle/som_rifle_mustafar_disruptor.iff", price = 25000 },
        { name = "Dlt 20 Rifle", template = "object/weapon/ranged/rifle/rifle_dlt20_npe.iff", price = 10000 },
        { name = "E-Web Rifle", template = "object/weapon/ranged/rifle/rifle_eweb.iff", price = 25000 },
        { name = "Elite Tusken Rifle", template = "object/weapon/ranged/rifle/rifle_tusken_elite.iff", price = 10000 },
        { name = "Ewok Festival of Love Crossbow", template = "object/weapon/ranged/rifle/rifle_love_day_crossbow.iff", price = 10000 },
        { name = "Fallann Hyper-Rifle", template = "object/weapon/ranged/rifle/rifle_adventurer.iff", price = 10000 },
        { name = "Flame Thrower", template = "object/weapon/ranged/rifle/quest_rifle_flame_thrower.iff", price = 50000 },
        { name = "Flame Thrower 2", template = "object/weapon/ranged/rifle/rifle_flame_thrower_light.iff", price = 50000 },
        { name = "Generic Rifle DP-23", template = "object/weapon/ranged/rifle/som_rifle_dp23_generic.iff", price = 10000 },
        { name = "Generic Rifle Mustafar Disruptor", template = "object/weapon/ranged/rifle/som_rifle_mustafar_disruptor_generic.iff", price = 25000 },
        { name = "Geo Drill", template = "object/weapon/ranged/rifle/rifle_geo_drill_generic.iff", price = 10000 },
        { name = "Geonosian Drill", template = "object/weapon/ranged/rifle/rifle_geo_drill.iff", price = 10000 },
        { name = "Heavy Lighting Rifle Static", template = "object/weapon/ranged/rifle/rifle_lightning_heavy_static.iff", price = 50000 },
        { name = "Heavy Lightning Cannon", template = "object/weapon/ranged/rifle/rifle_lightning_heavy.iff", price = 50000 },
        { name = "Ink", template = "object/weapon/ranged/rifle/rifle_massassi_ink_generic.iff", price = 10000 },
        { name = "Jinkins J-1 Rifle", template = "object/weapon/ranged/rifle/jinkins_j1_rifle.iff", price = 10000 },
        { name = "LD-1", template = "object/weapon/ranged/rifle/rifle_ld1_generic.iff", price = 10000 },
        { name = "LD-1 Rifle", template = "object/weapon/ranged/rifle/rifle_ld1.iff", price = 10000 },
        { name = "Light Laser Rifle", template = "object/weapon/ranged/rifle/rifle_laser_light.iff", price = 25000 },
        { name = "Light Lightning Cannon", template = "object/weapon/ranged/rifle/quest_rifle_lightning.iff", price = 50000 },
        { name = "Lightning Rifle", template = "object/weapon/ranged/rifle/rifle_lightning_light.iff", price = 50000 },
        { name = "Lolo's Bowcaster", template = "object/weapon/ranged/rifle/rifle_faux_bowcaster.iff", price = 10000 },
        { name = "Massassi Ink Rifle", template = "object/weapon/ranged/rifle/rifle_massassi_ink.iff", price = 10000 },
        { name = "Master Crafted Bowcaster", template = "object/weapon/ranged/rifle/rifle_bowcaster_master.iff", price = 10000 },
        { name = "NPE Rifle", template = "object/weapon/ranged/rifle/rifle_cdef_npe.iff", price = 10000 },
        { name = "Nak'tra Crystal Rifle", template = "object/weapon/ranged/rifle/ep3/rifle_naktra_crystal.iff", price = 25000 },
        { name = "Nullifier X", template = "object/weapon/ranged/rifle/ep3_loot_nullifier.iff", price = 10000 },
        { name = "Odara'Risll Rifle", template = "object/weapon/ranged/rifle/rifle_odararissl.iff", price = 10000 },
        { name = "Proton Rifle", template = "object/weapon/ranged/rifle/rifle_proton.iff", price = 25000 },
        { name = "Recon Bowcaster", template = "object/weapon/ranged/rifle/rifle_bowcaster_medium.iff", price = 10000 },
        { name = "Rifle Alliance Gauss", template = "object/weapon/ranged/rifle/rifle_alliance_gauss_generic.iff", price = 25000 },
        { name = "Rifle E-11", template = "object/weapon/ranged/rifle/rifle_e11_generic.iff", price = 10000 },
        { name = "Rifle PvP", template = "object/weapon/ranged/rifle/rifle_pvp.iff", price = 10000 },
        { name = "Rifle T21", template = "object/weapon/ranged/rifle/rifle_t21_generic.iff", price = 25000 },
        { name = "Rifle Tusken", template = "object/weapon/ranged/rifle/rifle_tusken_generic.iff", price = 10000 },
        { name = "SG-82", template = "object/weapon/ranged/rifle/rifle_sg82_npe.iff", price = 10000 },
        { name = "TC-22 Blaster Rifle Replica", template = "object/weapon/ranged/rifle/rifle_tc22_blaster.iff", price = 10000 },
        { name = "Trandoshan Hunter's Rifle Mark-1B", template = "object/weapon/ranged/rifle/ep3/rifle_trando_hunter_crafted.iff", price = 10000 },
        { name = "Trandoshan Hunting Rifle", template = "object/weapon/ranged/rifle/ep3/rifle_trando_hunter.iff", price = 10000 },
        { name = "Trandoshan Laser Rifle", template = "object/weapon/ranged/rifle/rifle_avatar_laser_trando.iff", price = 25000 },
        { name = "Tusken Berserker Rifle", template = "object/weapon/ranged/rifle/event_rifle_tusken_berserker.iff", price = 10000 },
        { name = "Vershyi Sharpshooter", template = "object/weapon/ranged/rifle/ep3_loot_sharpshooter.iff", price = 25000 },
        { name = "WESTAR-M5 Blaster Rifle", template = "object/weapon/ranged/rifle/rifle_westar_m5.iff", price = 10000 },
    } },
    { name = "NGE One-Handed Melee", items = {
        { name = "'Nova Edge' Sword", template = "object/weapon/melee/sword/sword_rebel.iff", price = 10000 },
        { name = "A Legendary Stun Baton", template = "object/weapon/melee/baton/baton_stun_legendary.iff", price = 10000 },
        { name = "Axe NPE", template = "object/weapon/melee/axe/axe_heavy_duty_npe.iff", price = 10000 },
        { name = "Baton Gaderiffi Elite", template = "object/weapon/melee/baton/baton_gaderiffi_elite.iff", price = 10000 },
        { name = "Blackbane Nail", template = "object/weapon/melee/knife/ep3_loot_blackbane.iff", price = 10000 },
        { name = "Blackscale Stun Stick", template = "object/weapon/melee/baton/baton_avatar_trando_stun_stick.iff", price = 10000 },
        { name = "Blade of Nyenthi'Oris", template = "object/weapon/melee/sword/ep3/sword_wookiee.iff", price = 25000 },
        { name = "Bloodshot Ripper", template = "object/weapon/melee/sword/ep3_loot_ripper.iff", price = 10000 },
        { name = "Champion's Sword", template = "object/weapon/melee/sword/sword_marauder.iff", price = 10000 },
        { name = "Crusader 'Templar' Sword", template = "object/weapon/melee/sword/sword_mandalorian.iff", price = 10000 },
        { name = "Dagger", template = "object/weapon/melee/knife/knife_dagger_static.iff", price = 10000 },
        { name = "Decorative Survival Knife", template = "object/weapon/melee/knife/knife_survival_decorative.iff", price = 10000 },
        { name = "Eventide Smasher", template = "object/weapon/melee/sword/ep3_loot_eventide.iff", price = 10000 },
        { name = "Generic Sword Mustafar Bandit", template = "object/weapon/melee/sword/som_sword_mustafar_bandit_generic.iff", price = 25000 },
        { name = "Generic Sword Obsidian", template = "object/weapon/melee/sword/som_sword_obsidian_generic.iff", price = 25000 },
        { name = "Junti", template = "object/weapon/melee/sword/sword_mace_junti_generic.iff", price = 10000 },
        { name = "Junti Mace", template = "object/weapon/melee/sword/sword_mace_junti.iff", price = 10000 },
        { name = "Kashyyyk Spiritblade", template = "object/weapon/melee/sword/sword_avatar_wke_spiritblade.iff", price = 25000 },
        { name = "Mandoviol Smasher", template = "object/weapon/melee/baton/mandoviol_smasher.iff", price = 10000 },
        { name = "Massassi Sword", template = "object/weapon/melee/sword/sword_massassi_generic.iff", price = 10000 },
        { name = "Mustafar Bandit Sword", template = "object/weapon/melee/sword/som_sword_mustafar_bandit.iff", price = 25000 },
        { name = "NPE 1 handed Sword", template = "object/weapon/melee/sword/sword_01_npe.iff", price = 10000 },
        { name = "NPE Gaffi", template = "object/weapon/melee/baton/baton_gaderiffi_npe.iff", price = 10000 },
        { name = "Nak'tra Crystal Knife", template = "object/weapon/melee/knife/ep3/knife_naktra_crystal.iff", price = 10000 },
        { name = "Obsidian Sword", template = "object/weapon/melee/sword/som_sword_obsidian.iff", price = 25000 },
        { name = "One Handed Athame", template = "object/weapon/melee/sword/sword_wod_sword.iff", price = 10000 },
        { name = "One Handed Boline", template = "object/weapon/melee/sword/sword_wod_scyth.iff", price = 10000 },
        { name = "RSF Sword", template = "object/weapon/melee/sword/sword_rsf.iff", price = 10000 },
        { name = "RSF Sword 2", template = "object/weapon/melee/sword/sword_rsf_generic.iff", price = 10000 },
        { name = "Rantok", template = "object/weapon/melee/sword/sword_rantok_generic.iff", price = 10000 },
        { name = "Sinew Wrapped Knife", template = "object/weapon/melee/knife/ep3/knife_trando_skinner.iff", price = 10000 },
        { name = "Sith Sword", template = "object/weapon/melee/sword/sword_pvp_bf_01.iff", price = 10000 },
        { name = "Survival Knife NPE", template = "object/weapon/melee/knife/knife_survival_npe.iff", price = 10000 },
        { name = "Sword", template = "object/weapon/melee/sword/ep3_loot_ripper_wod.iff", price = 10000 },
        { name = "Sword 2", template = "object/weapon/melee/sword/sword_wookiee.iff", price = 10000 },
        { name = "Sword 02", template = "object/weapon/melee/sword/sword_02_generic.iff", price = 25000 },
        { name = "Urnsor'is SoulLeecher", template = "object/weapon/melee/sword/sword_massassi.iff", price = 10000 },
        { name = "Xantha Smasher", template = "object/weapon/melee/baton/xantha_smasher.iff", price = 10000 },
        { name = "Xris Acid Sword", template = "object/weapon/melee/sword/sword_acid.iff", price = 25000 },
        { name = "a Sword 01", template = "object/weapon/melee/sword/sword_01_static.iff", price = 25000 },
    } },
    { name = "NGE Two-Handed Melee", items = {
        { name = "A Legendary Power Hammer", template = "object/weapon/melee/2h_sword/2h_sword_maul_legendary.iff", price = 25000 },
        { name = "Darstai'is Sickle", template = "object/weapon/melee/2h_sword/ep3_loot_sickle.iff", price = 10000 },
        { name = "Gamorrean Battleaxe", template = "object/weapon/melee/2h_sword/quest_2h_sword_battleaxe.iff", price = 10000 },
        { name = "Generic Obsidian Sword", template = "object/weapon/melee/2h_sword/som_2h_sword_obsidian_generic.iff", price = 10000 },
        { name = "Generic Tulrus Sword", template = "object/weapon/melee/2h_sword/som_2h_sword_tulrus_generic.iff", price = 10000 },
        { name = "Lifeblood Cleaver", template = "object/weapon/melee/2h_sword/ep3_loot_lifeblood.iff", price = 10000 },
        { name = "Malevolent Heavy Sword", template = "object/weapon/melee/2h_sword/som_2h_sword_massassi.iff", price = 10000 },
        { name = "Massassi Enforcer Blade", template = "object/weapon/melee/2h_sword/2h_sword_kun_massassi.iff", price = 25000 },
        { name = "N-K Executer", template = "object/weapon/melee/2h_sword/ep3_loot_executer.iff", price = 10000 },
        { name = "Power Hammer", template = "object/weapon/melee/2h_sword/quest_2h_sword_maul.iff", price = 10000 },
        { name = "Sickle", template = "object/weapon/melee/2h_sword/ep3_loot_sickle_wod.iff", price = 10000 },
        { name = "Two Handed Athame", template = "object/weapon/melee/2h_sword/2h_sword_wod_sword.iff", price = 25000 },
        { name = "Two Handed Boline", template = "object/weapon/melee/2h_sword/2h_sword_wod_scyth.iff", price = 25000 },
        { name = "Two-Handed Kashyyyk Sword", template = "object/weapon/melee/2h_sword/2h_sword_kashyyk.iff", price = 10000 },
        { name = "Two-Handed Obsidian Sword", template = "object/weapon/melee/2h_sword/som_2h_sword_obsidian.iff", price = 10000 },
        { name = "Two-Handed Sith Sword", template = "object/weapon/melee/2h_sword/2h_sword_sith.iff", price = 25000 },
        { name = "Two-Handed Sword", template = "object/weapon/melee/2h_sword/2h_sword_kashyyk_wod.iff", price = 25000 },
        { name = "Two-Handed Sword 2", template = "object/weapon/melee/2h_sword/2h_sword_sith_wod.iff", price = 25000 },
        { name = "Two-Handed Sword Battleaxe", template = "object/weapon/melee/2h_sword/2h_sword_battleaxe_npe.iff", price = 25000 },
        { name = "Two-Handed Sword Cleaver", template = "object/weapon/melee/2h_sword/2h_sword_cleaver_npe.iff", price = 25000 },
        { name = "Two-Handed Sword Katana", template = "object/weapon/melee/2h_sword/2h_sword_katana_generic.iff", price = 25000 },
        { name = "Two-Handed Sword Sith", template = "object/weapon/melee/2h_sword/2h_sword_sith_generic.iff", price = 25000 },
        { name = "Two-Handed Sword TOOTHPICK2", template = "object/weapon/melee/2h_sword/2h_sword_avatar_wke_toothpick2.iff", price = 25000 },
        { name = "Two-Handed Tulrus Sword", template = "object/weapon/melee/2h_sword/som_2h_sword_tulrus.iff", price = 10000 },
        { name = "Vibrosword", template = "object/weapon/melee/2h_sword/2h_sword_pvp_bf_01.iff", price = 25000 },
        { name = "Wookiee Toothpick", template = "object/weapon/melee/2h_sword/2h_sword_avatar_wke_toothpick.iff", price = 25000 },
    } },
    { name = "NGE Polearms", items = {
        { name = "A Legendary Nightsister Energy Lance", template = "object/weapon/melee/polearm/lance_nightsister_legendary.iff", price = 25000 },
        { name = "Acidic Paragon Vibro Axe", template = "object/weapon/melee/polearm/polearm_heroic_sd.iff", price = 25000 },
        { name = "Cryo Lance", template = "object/weapon/melee/polearm/lance_cryo.iff", price = 25000 },
        { name = "Electric Polearm", template = "object/weapon/melee/polearm/lance_electric_polearm.iff", price = 25000 },
        { name = "Electric Polearm 2", template = "object/weapon/melee/polearm/polearm_lance_electric_polearm.iff", price = 25000 },
        { name = "Gand Shockprod Staff", template = "object/weapon/melee/polearm/lance_gcw_gand_shockprod.iff", price = 25000 },
        { name = "Generic Obsidian Lance", template = "object/weapon/melee/polearm/som_lance_obsidian_generic.iff", price = 25000 },
        { name = "Generic Xandank Lance", template = "object/weapon/melee/polearm/som_lance_xandank_generic.iff", price = 25000 },
        { name = "Kaminoan Great Staff", template = "object/weapon/melee/polearm/lance_kaminoan.iff", price = 25000 },
        { name = "Kashyyyk Bladestick", template = "object/weapon/melee/polearm/lance_kashyyk.iff", price = 25000 },
        { name = "Kashyyyk Spirit Lance", template = "object/weapon/melee/polearm/ep3/lance_wookiee.iff", price = 25000 },
        { name = "Lance", template = "object/weapon/melee/polearm/ep3_loot_pestilence_wod.iff", price = 25000 },
        { name = "Lance Kaminoan", template = "object/weapon/melee/polearm/lance_kaminoan_generic.iff", price = 25000 },
        { name = "MagnaGuard Electrostaff", template = "object/weapon/melee/polearm/lance_staff_magna_guard.iff", price = 25000 },
        { name = "Massassi Lance", template = "object/weapon/melee/polearm/lance_massassi.iff", price = 25000 },
        { name = "NPE Lance", template = "object/weapon/melee/polearm/lance_controllerfp_npe.iff", price = 25000 },
        { name = "NPE Polearm", template = "object/weapon/melee/polearm/polearm_vibro_axe_npe.iff", price = 25000 },
        { name = "NPE Staff", template = "object/weapon/melee/polearm/lance_staff_wood_s1_npe.iff", price = 25000 },
        { name = "Obsidian Lance", template = "object/weapon/melee/polearm/som_lance_obsidian.iff", price = 25000 },
        { name = "Pestilence", template = "object/weapon/melee/polearm/ep3_loot_pestilence.iff", price = 25000 },
        { name = "Poisonspike", template = "object/weapon/melee/polearm/ep3_loot_poisonspike.iff", price = 25000 },
        { name = "Reinforced Staff NPE", template = "object/weapon/melee/polearm/lance_staff_wood_s2_npe.iff", price = 25000 },
        { name = "Shock Lance", template = "object/weapon/melee/polearm/lance_shock.iff", price = 25000 },
        { name = "Strike Assault Lance", template = "object/weapon/melee/polearm/ep3_loot_strike.iff", price = 25000 },
        { name = "Trandoshan Hunter's Lance", template = "object/weapon/melee/polearm/ep3/lance_trando.iff", price = 25000 },
        { name = "Twin Bladed Glaive", template = "object/weapon/melee/polearm/lance_wod_twin_blade.iff", price = 25000 },
        { name = "Wook Lance", template = "object/weapon/melee/polearm/lance_kashyyk_generic.iff", price = 25000 },
        { name = "Wookiee Heartlance", template = "object/weapon/melee/polearm/lance_avatar_wke_heartlance.iff", price = 25000 },
        { name = "Xandank Lance", template = "object/weapon/melee/polearm/som_lance_xandank.iff", price = 25000 },
    } },
    { name = "NGE Other Weapons", items = {
        { name = "Blaster Fist", template = "object/weapon/melee/special/blasterfist.iff", price = 10000 },
        { name = "Blasterfist", template = "object/weapon/melee/special/blasterfist_generic.iff", price = 10000 },
        { name = "Buzz-Knuck", template = "object/weapon/melee/special/pvp_bf_knuckler.iff", price = 10000 },
        { name = "Knuckles of the Katarn", template = "object/weapon/melee/special/ep3/wookiee_knuckler.iff", price = 10000 },
        { name = "Massasiknuckler", template = "object/weapon/melee/special/massassiknuckler_generic.iff", price = 10000 },
        { name = "Massassi Knuckler", template = "object/weapon/melee/special/massassiknuckler.iff", price = 10000 },
        { name = "Metal Combat Fan", template = "object/weapon/melee/special/fan_metal.iff", price = 10000 },
        { name = "NPE Vibro", template = "object/weapon/melee/special/vibroknuckler_npe.iff", price = 10000 },
        { name = "Necrosis Nightblade", template = "object/weapon/melee/special/ep3_loot_necrosis.iff", price = 10000 },
        { name = "Razor", template = "object/weapon/melee/special/blacksun_razor_generic.iff", price = 10000 },
        { name = "Sayormi Heartstriker", template = "object/weapon/melee/special/ep3_loot_heartstriker.iff", price = 10000 },
        { name = "Sayormi Soulstinger", template = "object/weapon/melee/special/ep3_loot_soulstinger.iff", price = 10000 },
        { name = "Spiked Knuckles", template = "object/weapon/melee/special/wookiee_knuckler_wod.iff", price = 10000 },
        { name = "Tenebrous Edge", template = "object/weapon/melee/special/punch_dagger.iff", price = 10000 },
        { name = "Vibroknuckler", template = "object/weapon/melee/special/vibroknuckler_static.iff", price = 10000 },
        { name = "Witches' War Fan", template = "object/weapon/melee/special/wod_war_fan.iff", price = 10000 },
    } },
    -- Solo (goal 7, nge_armor mod): CU/NGE armor sets from SWG Source. Stats are the stock pre-CU set each is
    -- closest to (troopers: stormtrooper; rebel sets: marine; Mandalorian; infiltrator: composite). Needs
    -- nge_armor.tre and the mod's server Lua. Per piece: 2,500 light sets, 5,000 trooper/marine, 10,000
    -- composite-class. Faction pieces keep their faction. Prices are the owner's.
    { name = "NGE Assault Trooper Armor", items = {
        { name = "Battle Worn Imperial Shock Trooper Armor Boots", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Chest Plate", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Helmet", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Left Bicep", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Left Bracer", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Leggings", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Right Bicep", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Armor Right Bracer", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Gloves", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Shock Trooper Utility Belt", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_utility_belt_gcw.iff", price = 2500 },
        { name = "Shock Trooper Armor Boots", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_boots.iff", price = 5000 },
        { name = "Shock Trooper Armor Chest Plate", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_chest_plate.iff", price = 5000 },
        { name = "Shock Trooper Armor Gloves", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_gloves.iff", price = 5000 },
        { name = "Shock Trooper Armor Helmet", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_helmet.iff", price = 5000 },
        { name = "Shock Trooper Armor Left Bicep", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bicep_l.iff", price = 5000 },
        { name = "Shock Trooper Armor Left Bracer", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bracer_l.iff", price = 5000 },
        { name = "Shock Trooper Armor Leggings", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_leggings.iff", price = 5000 },
        { name = "Shock Trooper Armor Right Bicep", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bicep_r.iff", price = 5000 },
        { name = "Shock Trooper Armor Right Bracer", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_bracer_r.iff", price = 5000 },
        { name = "Shock Trooper Armor Utility Belt", template = "object/tangible/wearables/armor/assault_trooper/armor_assault_trooper_utility_belt.iff", price = 2500 },
    } },
    { name = "NGE Bounty Hunter Armor", items = {
        { name = "Crafted Bounty Hunter Belt", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_belt.iff", price = 2500 },
        { name = "Crafted Bounty Hunter Boots", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_boots.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Chest Plate", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_chest_plate.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Gloves", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_gloves.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Helmet", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_helmet.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Left Bicep Armor", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_bicep_l.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Left Bracer Armor", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_bracer_l.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Leg Armor", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_leggings.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Right Bicep Armor", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_bicep_r.iff", price = 5000 },
        { name = "Crafted Bounty Hunter Right Bracer Armor", template = "object/tangible/wearables/armor/bounty_hunter/armor_bounty_hunter_crafted_bracer_r.iff", price = 5000 },
    } },
    { name = "NGE Chitin Armor", items = {
        { name = "Chitin Acklay Bicep (Left)", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_bicep_l.iff", price = 2500 },
        { name = "Chitin Acklay Bicep (Right)", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_bicep_r.iff", price = 2500 },
        { name = "Chitin Acklay Boots", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_boots.iff", price = 2500 },
        { name = "Chitin Acklay Bracer (Left)", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_bracer_l.iff", price = 2500 },
        { name = "Chitin Acklay Bracer (Right)", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_bracer_r.iff", price = 2500 },
        { name = "Chitin Acklay Chest Plate", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_chest_plate.iff", price = 2500 },
        { name = "Chitin Acklay Gloves", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_gloves.iff", price = 2500 },
        { name = "Chitin Acklay Helmet", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_helmet.iff", price = 2500 },
        { name = "Chitin Acklay Leggings", template = "object/tangible/wearables/armor/chitin/armor_chitin_acklay_leggings.iff", price = 2500 },
    } },
    { name = "NGE Clone Trooper Armor", items = {
        { name = "Katarn Armor Belt", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_belt.iff", price = 2500 },
        { name = "Katarn Armor Belt 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_belt.iff", price = 2500 },
        { name = "Katarn Armor Belt 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_belt.iff", price = 2500 },
        { name = "Katarn Armor Boots", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_boots.iff", price = 5000 },
        { name = "Katarn Armor Boots 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_boots.iff", price = 5000 },
        { name = "Katarn Armor Boots 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_boots.iff", price = 5000 },
        { name = "Katarn Armor Chest Plate", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_chest_plate.iff", price = 5000 },
        { name = "Katarn Armor Chest Plate 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_chest_plate.iff", price = 5000 },
        { name = "Katarn Armor Chest Plate 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_chest_plate.iff", price = 5000 },
        { name = "Katarn Armor Gloves", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_gloves.iff", price = 5000 },
        { name = "Katarn Armor Gloves 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_gloves.iff", price = 5000 },
        { name = "Katarn Armor Gloves 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_gloves.iff", price = 5000 },
        { name = "Katarn Armor Helmet", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_helmet.iff", price = 5000 },
        { name = "Katarn Armor Helmet 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_helmet.iff", price = 5000 },
        { name = "Katarn Armor Helmet 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_helmet.iff", price = 5000 },
        { name = "Katarn Armor Left Bicep", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_bicep_l.iff", price = 5000 },
        { name = "Katarn Armor Left Bicep 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_bicep_l.iff", price = 5000 },
        { name = "Katarn Armor Left Bicep 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_bicep_l.iff", price = 5000 },
        { name = "Katarn Armor Left Bracer", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_bracer_l.iff", price = 5000 },
        { name = "Katarn Armor Left Bracer 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_bracer_l.iff", price = 5000 },
        { name = "Katarn Armor Left Bracer 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_bracer_l.iff", price = 5000 },
        { name = "Katarn Armor Leggings", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_leggings.iff", price = 5000 },
        { name = "Katarn Armor Leggings 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_leggings.iff", price = 5000 },
        { name = "Katarn Armor Leggings 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_leggings.iff", price = 5000 },
        { name = "Katarn Armor Right Bicep", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_bicep_r.iff", price = 5000 },
        { name = "Katarn Armor Right Bicep 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_bicep_r.iff", price = 5000 },
        { name = "Katarn Armor Right Bicep 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_bicep_r.iff", price = 5000 },
        { name = "Katarn Armor Right Bracer", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_imperial_s01_bracer_r.iff", price = 5000 },
        { name = "Katarn Armor Right Bracer 2", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_neutral_s01_bracer_r.iff", price = 5000 },
        { name = "Katarn Armor Right Bracer 3", template = "object/tangible/wearables/armor/clone_trooper/armor_clone_trooper_rebel_s01_bracer_r.iff", price = 5000 },
    } },
    { name = "NGE Deathtrooper Armor", items = {
        { name = "Advanced Deathtrooper Armor Boots", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_boots.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_chest_plate.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Gloves", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_gloves.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Helmet", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_helmet.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_bicep_l.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_bracer_l.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Leggings", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_leggings.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_bicep_r.iff", price = 5000 },
        { name = "Advanced Deathtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_advanced_bracer_r.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Boots", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_boots.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_chest_plate.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Gloves", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_gloves.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Helmet", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_helmet.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_bicep_l.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_bracer_l.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Leggings", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_leggings.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_bicep_r.iff", price = 5000 },
        { name = "Basic Deathtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_bracer_r.iff", price = 5000 },
        { name = "Deathtrooper Armor Utility Belt", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_utility_belt.iff", price = 2500 },
        { name = "Standard Deathtrooper Armor Boots", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_boots.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_chest_plate.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Gloves", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_gloves.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Helmet", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_helmet.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_bicep_l.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_bracer_l.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Leggings", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_leggings.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_bicep_r.iff", price = 5000 },
        { name = "Standard Deathtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/deathtrooper/armor_deathtrooper_standard_bracer_r.iff", price = 5000 },
    } },
    { name = "NGE Galactic Marine Armor", items = {
        { name = "Battle Worn Imperial Galactic Marine Armor Boots", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Chest Plate", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Helmet", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Left Bicep", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Left Bracer", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Leggings", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Right Bicep", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Armor Right Bracer", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Galactic Marine Belt", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_belt_gcw.iff", price = 2500 },
        { name = "Battle Worn Imperial Galactic Marine Gloves", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_gloves_gcw.iff", price = 5000 },
        { name = "Galactic Marine Armor Boots", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_boots.iff", price = 5000 },
        { name = "Galactic Marine Armor Chest Plate", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_chest_plate.iff", price = 5000 },
        { name = "Galactic Marine Armor Helmet", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_helmet.iff", price = 5000 },
        { name = "Galactic Marine Armor Left Bicep", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bicep_l.iff", price = 5000 },
        { name = "Galactic Marine Armor Left Bracer", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bracer_l.iff", price = 5000 },
        { name = "Galactic Marine Armor Leggings", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_leggings.iff", price = 5000 },
        { name = "Galactic Marine Armor Right Bicep", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bicep_r.iff", price = 5000 },
        { name = "Galactic Marine Armor Right Bracer", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_bracer_r.iff", price = 5000 },
        { name = "Galactic Marine Belt", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_belt.iff", price = 2500 },
        { name = "Galactic Marine Gloves", template = "object/tangible/wearables/armor/galactic_marine/armor_galactic_marine_gloves.iff", price = 5000 },
    } },
    { name = "NGE Infiltrator Armor", items = {
        { name = "Infiltrator Armor Belt", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_belt.iff", price = 2500 },
        { name = "Infiltrator Armor Belt 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_belt.iff", price = 2500 },
        { name = "Infiltrator Armor Boots", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_boots.iff", price = 10000 },
        { name = "Infiltrator Armor Boots 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_boots.iff", price = 10000 },
        { name = "Infiltrator Armor Chest Plate", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_chest_plate.iff", price = 10000 },
        { name = "Infiltrator Armor Chest Plate 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_chest_plate.iff", price = 10000 },
        { name = "Infiltrator Armor Gloves", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_gloves.iff", price = 10000 },
        { name = "Infiltrator Armor Gloves 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_gloves.iff", price = 10000 },
        { name = "Infiltrator Armor Helmet", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_helmet.iff", price = 10000 },
        { name = "Infiltrator Armor Helmet 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_helmet.iff", price = 10000 },
        { name = "Infiltrator Armor Left Bicep", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_bicep_l.iff", price = 10000 },
        { name = "Infiltrator Armor Left Bicep 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_bicep_l.iff", price = 10000 },
        { name = "Infiltrator Armor Left Bracer", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_bracer_l.iff", price = 10000 },
        { name = "Infiltrator Armor Left Bracer 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_bracer_l.iff", price = 10000 },
        { name = "Infiltrator Armor Leggings", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_leggings.iff", price = 10000 },
        { name = "Infiltrator Armor Leggings 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_leggings.iff", price = 10000 },
        { name = "Infiltrator Armor Right Bicep", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_bicep_r.iff", price = 10000 },
        { name = "Infiltrator Armor Right Bicep 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_bicep_r.iff", price = 10000 },
        { name = "Infiltrator Armor Right Bracer", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s01_bracer_r.iff", price = 10000 },
        { name = "Infiltrator Armor Right Bracer 2", template = "object/tangible/wearables/armor/infiltrator/armor_infiltrator_s02_bracer_r.iff", price = 10000 },
    } },
    { name = "NGE Ithorian Defender Armor", items = {
        { name = "Ithorian Defender Bicep (Left)", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_bicep_l_camo.iff", price = 2500 },
        { name = "Ithorian Defender Bicep (Right)", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_bicep_r_camo.iff", price = 2500 },
        { name = "Ithorian Defender Boots", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_boots_camo.iff", price = 2500 },
        { name = "Ithorian Defender Bracer (Left)", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_bracer_l_camo.iff", price = 2500 },
        { name = "Ithorian Defender Bracer (Right)", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_bracer_r_camo.iff", price = 2500 },
        { name = "Ithorian Defender Chest Plate", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_chest_plate_camo.iff", price = 2500 },
        { name = "Ithorian Defender Gloves", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_gloves_camo.iff", price = 2500 },
        { name = "Ithorian Defender Helmet", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_helmet_camo.iff", price = 2500 },
        { name = "Ithorian Defender Leggings", template = "object/tangible/wearables/armor/ithorian_defender/ith_armor_s01_leggings_camo.iff", price = 2500 },
    } },
    { name = "NGE Kashyyykian Black Mountain Armor", items = {
        { name = "Kashyyykian Black Mountain Chest Plate", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_chestplate.iff", price = 2500 },
        { name = "Kashyyykian Black Mountain Chest Plate 2", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_chestplate_camo.iff", price = 2500 },
        { name = "Kashyyykian Black Mountain Left Bicep", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bicep_l.iff", price = 5000 },
        { name = "Kashyyykian Black Mountain Left Bicep 2", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bicep_l_camo.iff", price = 5000 },
        { name = "Kashyyykian Black Mountain Left Bracer", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bracer_l_camo.iff", price = 2500 },
        { name = "Kashyyykian Black Mountain Leggings", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_leggings_camo.iff", price = 2500 },
        { name = "Kashyyykian Black Mountain Right Bicep", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bicep_r.iff", price = 5000 },
        { name = "Kashyyykian Black Mountain Right Bicep 2", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bicep_r_camo.iff", price = 5000 },
        { name = "Kashyyykian Black Mountain Right Bracer", template = "object/tangible/wearables/armor/kashyyykian_black_mtn/armor_kashyyykian_black_mtn_bracer_r_camo.iff", price = 2500 },
    } },
    { name = "NGE Kashyyykian Ceremonial Armor", items = {
        { name = "Kashyyykian Ceremonial Chest Plate", template = "object/tangible/wearables/armor/kashyyykian_ceremonial/armor_kashyyykian_ceremonial_chestplate.iff", price = 2500 },
        { name = "Kashyyykian Ceremonial Left Bicep", template = "object/tangible/wearables/armor/kashyyykian_ceremonial/armor_kashyyykian_ceremonial_bicep_l.iff", price = 5000 },
        { name = "Kashyyykian Ceremonial Right Bicep", template = "object/tangible/wearables/armor/kashyyykian_ceremonial/armor_kashyyykian_ceremonial_bicep_r.iff", price = 5000 },
    } },
    { name = "NGE Kashyyykian Hunting Armor", items = {
        { name = "Kashyyykian Hunting Chest Plate", template = "object/tangible/wearables/armor/kashyyykian_hunting/armor_kashyyykian_hunting_chestplate.iff", price = 10000 },
        { name = "Kashyyykian Hunting Left Bicep", template = "object/tangible/wearables/armor/kashyyykian_hunting/armor_kashyyykian_hunting_bicep_l.iff", price = 5000 },
        { name = "Kashyyykian Hunting Right Bicep", template = "object/tangible/wearables/armor/kashyyykian_hunting/armor_kashyyykian_hunting_bicep_r.iff", price = 5000 },
    } },
    { name = "NGE Mandalorian (Imperial) Armor", items = {
        { name = "Crusader Mark III Belt", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_belt.iff", price = 2500 },
        { name = "Crusader Mark III Boots", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_boots.iff", price = 10000 },
        { name = "Crusader Mark III Chest Plate", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_chest_plate.iff", price = 10000 },
        { name = "Crusader Mark III Gloves", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_gloves.iff", price = 10000 },
        { name = "Crusader Mark III Helmet", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_helmet.iff", price = 10000 },
        { name = "Crusader Mark III Left Bicep", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_bicep_l.iff", price = 10000 },
        { name = "Crusader Mark III Left Bracer", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_bracer_l.iff", price = 10000 },
        { name = "Crusader Mark III Leggings", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_leggings.iff", price = 10000 },
        { name = "Crusader Mark III Right Bicep", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_bicep_r.iff", price = 10000 },
        { name = "Crusader Mark III Right Bracer", template = "object/tangible/wearables/armor/mandalorian_imperial/armor_mandalorian_imperial_bracer_r.iff", price = 10000 },
    } },
    { name = "NGE Mandalorian (Rebel) Armor", items = {
        { name = "Crusader Mark II Belt", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_belt.iff", price = 2500 },
        { name = "Crusader Mark II Boots", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_boots.iff", price = 10000 },
        { name = "Crusader Mark II Chest Plate", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_chest_plate.iff", price = 10000 },
        { name = "Crusader Mark II Gloves", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_gloves.iff", price = 10000 },
        { name = "Crusader Mark II Helmet", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_helmet.iff", price = 10000 },
        { name = "Crusader Mark II Left Bicep", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_bicep_l.iff", price = 10000 },
        { name = "Crusader Mark II Left Bracer", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_bracer_l.iff", price = 10000 },
        { name = "Crusader Mark II Leggings", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_leggings.iff", price = 10000 },
        { name = "Crusader Mark II Right Bicep", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_bicep_r.iff", price = 10000 },
        { name = "Crusader Mark II Right Bracer", template = "object/tangible/wearables/armor/mandalorian_rebel/armor_mandalorian_rebel_bracer_r.iff", price = 10000 },
    } },
    { name = "NGE Marauder Armor", items = {
        { name = "Marauder Armor Boots", template = "object/tangible/wearables/armor/marauder/armor_marauder_s01_boots.iff", price = 2500 },
        { name = "Marauder Armor Gloves", template = "object/tangible/wearables/armor/marauder/armor_marauder_s02_gloves.iff", price = 2500 },
        { name = "Marauder Armor Helmet", template = "object/tangible/wearables/armor/marauder/armor_marauder_s02_helmet.iff", price = 2500 },
    } },
    { name = "NGE Marine Armor", items = {
        { name = "Battle Worn Rebel Marine Armor Chest Plate", template = "object/tangible/wearables/armor/marine/armor_marine_chest_plate_rebel_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Helmet", template = "object/tangible/wearables/armor/marine/armor_marine_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Left Bicep", template = "object/tangible/wearables/armor/marine/armor_marine_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Left Bracer", template = "object/tangible/wearables/armor/marine/armor_marine_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Leggings", template = "object/tangible/wearables/armor/marine/armor_marine_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Right Bicep", template = "object/tangible/wearables/armor/marine/armor_marine_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Armor Right Bracer", template = "object/tangible/wearables/armor/marine/armor_marine_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Boots", template = "object/tangible/wearables/armor/marine/armor_marine_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Gloves", template = "object/tangible/wearables/armor/marine/armor_marine_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Marine Utility Belt", template = "object/tangible/wearables/armor/marine/armor_marine_belt_gcw.iff", price = 2500 },
        { name = "Marine Armor Gloves", template = "object/tangible/wearables/armor/marine/armor_marine_gloves.iff", price = 5000 },
        { name = "Marine Armor Left Bracer", template = "object/tangible/wearables/armor/marine/armor_marine_bracer_l.iff", price = 5000 },
        { name = "Marine Armor Right Bracer", template = "object/tangible/wearables/armor/marine/armor_marine_bracer_r.iff", price = 5000 },
    } },
    { name = "NGE Rebel Assault Armor", items = {
        { name = "Battle Worn Rebel Assault Armor Boots", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Helmet", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Leggings", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Gloves", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Assault Utility Belt", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_belt_gcw.iff", price = 2500 },
        { name = "Rebel Assault Armor Boots", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_boots.iff", price = 5000 },
        { name = "Rebel Assault Armor Boots 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_boots_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_chest_plate.iff", price = 5000 },
        { name = "Rebel Assault Armor Chest Plate 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_chest_plate_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Gloves", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_gloves.iff", price = 5000 },
        { name = "Rebel Assault Armor Gloves 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_gloves_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Helmet", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_helmet.iff", price = 5000 },
        { name = "Rebel Assault Armor Helmet 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_helmet_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_l.iff", price = 5000 },
        { name = "Rebel Assault Armor Left Bicep 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_l_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_l.iff", price = 5000 },
        { name = "Rebel Assault Armor Left Bracer 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_l_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Leggings", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_leggings.iff", price = 5000 },
        { name = "Rebel Assault Armor Leggings 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_leggings_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_r.iff", price = 5000 },
        { name = "Rebel Assault Armor Right Bicep 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bicep_r_camo.iff", price = 5000 },
        { name = "Rebel Assault Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_r.iff", price = 5000 },
        { name = "Rebel Assault Armor Right Bracer 2", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_bracer_r_camo.iff", price = 5000 },
        { name = "Rebel Assault Belt", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_belt.iff", price = 2500 },
        { name = "Rebel Assault Belt (Camo)", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_assault_belt_camo.iff", price = 2500 },
        { name = "Rebel Spec Ops Belt", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_belt.iff", price = 2500 },
        { name = "Rebel Spec Ops Bicep (Left)", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_bicep_l.iff", price = 5000 },
        { name = "Rebel Spec Ops Bicep (Right)", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_bicep_r.iff", price = 5000 },
        { name = "Rebel Spec Ops Boots", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_boots.iff", price = 5000 },
        { name = "Rebel Spec Ops Bracer (Left)", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_bracer_l.iff", price = 5000 },
        { name = "Rebel Spec Ops Bracer (Right)", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_bracer_r.iff", price = 5000 },
        { name = "Rebel Spec Ops Chest Plate", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_chest_plate.iff", price = 5000 },
        { name = "Rebel Spec Ops Gloves", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_gloves.iff", price = 5000 },
        { name = "Rebel Spec Ops Helmet", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_helmet.iff", price = 5000 },
        { name = "Rebel Spec Ops Leggings", template = "object/tangible/wearables/armor/rebel_assault/armor_rebel_spec_ops_leggings.iff", price = 5000 },
    } },
    { name = "NGE Rebel Battle Armor", items = {
        { name = "Battle Worn Rebel Battle Armor Boots", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Helmet", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Leggings", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Gloves", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel Battle Utility Belt", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_belt_gcw.iff", price = 2500 },
        { name = "Rebel Battle Armor Boots", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_boots.iff", price = 5000 },
        { name = "Rebel Battle Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_chest_plate.iff", price = 5000 },
        { name = "Rebel Battle Armor Gloves", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_gloves.iff", price = 5000 },
        { name = "Rebel Battle Armor Helmet", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_helmet.iff", price = 5000 },
        { name = "Rebel Battle Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bicep_l.iff", price = 5000 },
        { name = "Rebel Battle Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bracer_l.iff", price = 5000 },
        { name = "Rebel Battle Armor Leggings", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_leggings.iff", price = 5000 },
        { name = "Rebel Battle Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bicep_r.iff", price = 5000 },
        { name = "Rebel Battle Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_bracer_r.iff", price = 5000 },
        { name = "Rebel Battle Belt", template = "object/tangible/wearables/armor/rebel_battle/armor_rebel_battle_belt.iff", price = 2500 },
    } },
    { name = "NGE Rebel Snow Armor", items = {
        { name = "Alliance Cold Weather Belt", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_belt.iff", price = 2500 },
        { name = "Alliance Cold Weather Boots", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_boots.iff", price = 5000 },
        { name = "Alliance Cold Weather Gloves", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_gloves.iff", price = 5000 },
        { name = "Alliance Cold Weather Headgear", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_helmet.iff", price = 5000 },
        { name = "Alliance Cold Weather Left Bicep", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_bicep_l.iff", price = 5000 },
        { name = "Alliance Cold Weather Left Bracer", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_bracer_l.iff", price = 5000 },
        { name = "Alliance Cold Weather Leggings", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_leggings.iff", price = 5000 },
        { name = "Alliance Cold Weather Padded Vest", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_chest_plate.iff", price = 5000 },
        { name = "Alliance Cold Weather Right Bicep", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_bicep_r.iff", price = 5000 },
        { name = "Alliance Cold Weather Right Bracer", template = "object/tangible/wearables/armor/rebel_snow/armor_rebel_snow_bracer_r.iff", price = 5000 },
    } },
    { name = "NGE Rebel Special Forces Armor", items = {
        { name = "Battle Worn Rebel SpecForce Armor Boots", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Helmet", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Leggings", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Gloves", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Rebel SpecForce Utility Belt", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_belt_gcw.iff", price = 2500 },
        { name = "Rebel SpecForce Armor Boots", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_boots.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Chest Plate", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_chest_plate.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Helmet", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_helmet.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Left Bicep", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bicep_l.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Left Bracer", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bracer_l.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Leggings", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_leggings.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Right Bicep", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bicep_r.iff", price = 5000 },
        { name = "Rebel SpecForce Armor Right Bracer", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_bracer_r.iff", price = 5000 },
        { name = "Rebel SpecForce Belt", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_belt.iff", price = 2500 },
        { name = "Rebel SpecForce Gloves", template = "object/tangible/wearables/armor/rebel_spec_force/armor_rebel_spec_force_gloves.iff", price = 5000 },
    } },
    { name = "NGE Scout Trooper Armor", items = {
        { name = "Battle Worn Imperial Scout Trooper Armor Boots", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Chest Plate", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Helmet", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_helmet_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Left Bicep", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Left Bracer", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Leggings", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Right Bicep", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Armor Right Bracer", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Gloves", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Scout Trooper Utility Belt", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_utility_belt_gcw.iff", price = 2500 },
        { name = "Scout Trooper Armor Boots", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_boots.iff", price = 5000 },
        { name = "Scout Trooper Armor Boots 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_boots_camo.iff", price = 5000 },
        { name = "Scout Trooper Armor Chest Plate", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_chest_plate.iff", price = 5000 },
        { name = "Scout Trooper Armor Chest Plate 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_chest_plate_camo.iff", price = 5000 },
        { name = "Scout Trooper Armor Helmet", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_helmet.iff", price = 5000 },
        { name = "Scout Trooper Armor Helmet 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_helmet_camo.iff", price = 5000 },
        { name = "Scout Trooper Armor Left Bicep", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_camo_l.iff", price = 5000 },
        { name = "Scout Trooper Armor Left Bicep 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_l.iff", price = 5000 },
        { name = "Scout Trooper Armor Left Bracer", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_camo_l.iff", price = 5000 },
        { name = "Scout Trooper Armor Left Bracer 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_l.iff", price = 5000 },
        { name = "Scout Trooper Armor Right Bicep", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_camo_r.iff", price = 5000 },
        { name = "Scout Trooper Armor Right Bicep 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bicep_r.iff", price = 5000 },
        { name = "Scout Trooper Armor Right Bracer", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_camo_r.iff", price = 5000 },
        { name = "Scout Trooper Armor Right Bracer 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_bracer_r.iff", price = 5000 },
        { name = "Scout Trooper Armor Utility Belt", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_utility_belt.iff", price = 2500 },
        { name = "Scout Trooper Armor Utility Belt 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_utility_belt_camo.iff", price = 2500 },
        { name = "Scout Trooper Gloves", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_gloves.iff", price = 5000 },
        { name = "Scout Trooper Gloves 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_gloves_camo.iff", price = 5000 },
        { name = "Scout Trooper Leggings", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_leggings.iff", price = 5000 },
        { name = "Scout Trooper Leggings 2", template = "object/tangible/wearables/armor/scout_trooper/armor_scout_trooper_leggings_camo.iff", price = 5000 },
    } },
    { name = "NGE Snowtrooper Armor", items = {
        { name = "Snowtrooper Armor Boots", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_boots.iff", price = 5000 },
        { name = "Snowtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_chest_plate.iff", price = 5000 },
        { name = "Snowtrooper Armor Helmet", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_helmet.iff", price = 5000 },
        { name = "Snowtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_bicep_l.iff", price = 5000 },
        { name = "Snowtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_bracer_l.iff", price = 5000 },
        { name = "Snowtrooper Armor Leggings", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_leggings.iff", price = 5000 },
        { name = "Snowtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_bicep_r.iff", price = 5000 },
        { name = "Snowtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_bracer_r.iff", price = 5000 },
        { name = "Snowtrooper Belt", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_belt.iff", price = 2500 },
        { name = "Snowtrooper Gloves", template = "object/tangible/wearables/armor/snowtrooper/armor_snowtrooper_gloves.iff", price = 5000 },
    } },
    { name = "NGE Stormtrooper Armor", items = {
        { name = "Battle Worn Imperial Stormtrooper Armor Boots", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_boots_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_chest_plate_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bicep_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bracer_l_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Leggings", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_leggings_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bicep_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bracer_r_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Belt", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_utility_belt_gcw.iff", price = 2500 },
        { name = "Battle Worn Imperial Stormtrooper Gloves", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_gloves_gcw.iff", price = 5000 },
        { name = "Battle Worn Imperial Stormtrooper Helmet", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_helmet_gcw.iff", price = 5000 },
        { name = "Stormtrooper Armor Boots", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_boots_camo.iff", price = 5000 },
        { name = "Stormtrooper Armor Chest Plate", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_chest_plate_camo.iff", price = 5000 },
        { name = "Stormtrooper Armor Gloves", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_gloves_camo.iff", price = 5000 },
        { name = "Stormtrooper Armor Helmet", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_helmet_camo.iff", price = 5000 },
        { name = "Stormtrooper Armor Left Bicep", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bicep_camo_l.iff", price = 5000 },
        { name = "Stormtrooper Armor Left Bracer", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bracer_camo_l.iff", price = 5000 },
        { name = "Stormtrooper Armor Leggings", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_leggings_camo.iff", price = 5000 },
        { name = "Stormtrooper Armor Right Bicep", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bicep_camo_r.iff", price = 5000 },
        { name = "Stormtrooper Armor Right Bracer", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_bracer_camo_r.iff", price = 5000 },
        { name = "Stormtrooper Armor Utility Belt", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_utility_belt_camo.iff", price = 2500 },
        { name = "Stormtrooper Chest Plate Groupleader (GCW)", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_chest_plate_groupleader_gcw.iff", price = 5000 },
        { name = "Stormtrooper Pvp Officer Chest Plate", template = "object/tangible/wearables/armor/stormtrooper/armor_stormtrooper_pvp_officer_chest_plate.iff", price = 5000 },
    } },
    { name = "NGE Tantel Armor", items = {
        { name = "Tantel Armor Gloves", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_gloves.iff", price = 5000 },
        { name = "Tantel Armor Left Bicep", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_bicep_l.iff", price = 5000 },
        { name = "Tantel Armor Left Bracer", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_bracer_l.iff", price = 5000 },
        { name = "Tantel Armor Pants", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_leggings.iff", price = 5000 },
        { name = "Tantel Armor Right Bicep", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_bicep_r.iff", price = 5000 },
        { name = "Tantel Armor Right Bracer", template = "object/tangible/wearables/armor/tantel/armor_tantel_skreej_bracer_r.iff", price = 5000 },
    } }
}

registerScreenPlay("WeaponArmorVendor", true)

function WeaponArmorVendor:start()
end

function WeaponArmorVendor:openCategoryMenu(pPlayer, pNpc)
    if (pPlayer == nil) then
        return
    end

    local sui = SuiListBox.new("WeaponArmorVendor", "handleCategorySelection")
    sui.setTargetNetworkId(SceneObject(pNpc):getObjectID())
    sui.setTitle("Weapon & Armor Dealer")
    sui.setPrompt("Choose a weapon or armor category.")

    for i = 1, #self.categories, 1 do
        sui.add(self.categories[i].name, tostring(i - 1))
    end

    sui.sendTo(pPlayer)
end

function WeaponArmorVendor:handleCategorySelection(pPlayer, pSui, eventIndex, args)
    if (pPlayer == nil or args == nil or args == "") then
        return
    end

    local selectedIndex = tonumber(args)

    if (selectedIndex == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor category selection.")
        return
    end

    local categoryIndex = selectedIndex + 1

    if (self.categories[categoryIndex] == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor category.")
        return
    end

    self:openItemMenu(pPlayer, categoryIndex)
end

function WeaponArmorVendor:openItemMenu(pPlayer, categoryIndex)
    if (pPlayer == nil) then
        return
    end

    local category = self.categories[categoryIndex]

    if (category == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor category.")
        return
    end

    writeData(SceneObject(pPlayer):getObjectID() .. ":weaponArmorVendorCategory", categoryIndex)

    local sui = SuiListBox.new("WeaponArmorVendor", "handleItemSelection")
    sui.setTitle(category.name)
    sui.setPrompt("Select an item to buy. Prices are shown beside each item.")

    for i = 1, #category.items, 1 do
        local item = category.items[i]
        sui.add(item.name .. " - " .. item.price .. " credits", tostring(i - 1))
    end

    sui.sendTo(pPlayer)
end

function WeaponArmorVendor:handleItemSelection(pPlayer, pSui, eventIndex, args)
    if (pPlayer == nil or args == nil or args == "") then
        return
    end

    local categoryIndex = readData(SceneObject(pPlayer):getObjectID() .. ":weaponArmorVendorCategory")
    deleteData(SceneObject(pPlayer):getObjectID() .. ":weaponArmorVendorCategory")

    if (categoryIndex == nil or categoryIndex == 0 or self.categories[categoryIndex] == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor category.")
        return
    end

    local selectedIndex = tonumber(args)

    if (selectedIndex == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor item selection.")
        return
    end

    local itemIndex = selectedIndex + 1
    local category = self.categories[categoryIndex]

    if (category.items[itemIndex] == nil) then
        CreatureObject(pPlayer):sendSystemMessage("Invalid weapon or armor item.")
        return
    end

    self:buyItem(pPlayer, category.items[itemIndex])
end

function WeaponArmorVendor:buyItem(pPlayer, item)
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
