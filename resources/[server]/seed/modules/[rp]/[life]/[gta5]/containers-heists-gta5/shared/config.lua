--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

MinCopsToStart = CHECK_SERVER_ID("unity_legacy") and 4 or 6
InfluencePoints = 200

UseBagInAnim = true

Objects = {
    container = "tr_prop_tr_container_01a",
    containerCollision = "tr_prop_tr_cont_coll_01a",
    lock = "tr_prop_tr_lock_01a",
    grinder = "tr_prop_tr_grinder_01a",
    bag = "hei_p_m_bag_var22_arm_s",
}

Animations = {
    bag = "action_bag",
    container = "action_container",
    lock = "action_lock",
    grinder = "action_angle_grinder",
    ped = "action",
}

AnimDict = {
    male = "anim@scripted@player@mission@tunf_train_ig1_container_p1@male@",
    heeled = "anim@scripted@player@mission@tunf_train_ig1_container_p1@heeled@",
}

Ptfx = {
    dict = "scr_tn_tr",
    effect = "scr_tn_tr_angle_grinder_sparks",
}

AudioBank = "dlc_tuner/dlc_tuner_generic"

AnimDuration = 11400

AnimEvents = {
    ptfxStart = `vfx_tun_angle_grind_start`,
    ptfxStop = `vfx_tun_angle_grind_stop`,
}

TimeBeforeClosingDoors = 5 * 60
TimeBeforeReset = 2 * 60 * 60
EnablePoliceAlert = true

LootAnim = {
    dict = 'anim@gangops@facility@servers@bodysearch@',
    name = 'player_search',
    duration = 4000,
}

EjectOffset = vec3(0.0, -2.5, 0.0)

InsidePropOffset = vec3(0.0, 0.5, 0.2)

Containers = {
    vec4(1218.380, -2931.632, 4.866, 271.0),
    vec4(1218.332, -2927.278, 4.866, 271.0),
    vec4(1218.322, -2922.429, 4.866, 271.0),

    vec4(-1044.259, -2021.059, 12.162, 316.0),
    vec4(-1047.805, -2017.321, 12.162, 316.0),
    vec4(-1052.011, -2013.810, 12.162, 316.0),

    vec4(1733.184, -1544.035, 111.700, 75.0),
    vec4(1734.309, -1540.069, 111.712, 75.0),
    vec4(1736.184, -1534.715, 111.683, 75.0),

    vec4(485.705, -2134.505, 4.918, 45.0),
    vec4(482.888, -2137.702, 4.918, 45.0),
    vec4(480.191, -2141.045, 4.918, 45.0),

    vec4(693.062, -957.617, 22.757, 269.0),
    vec4(692.933, -961.726, 22.754, 269.0),
    vec4(693.074, -966.020, 22.773, 269.0),

    vec4(1726.126, 3322.569, 40.224, 16.0),
    vec4(1730.113, 3323.455, 40.224, 16.0),
    vec4(1735.231, 3324.150, 40.224, 16.0),

    vec4(167.901, 2747.880, 42.397, 90.0),
    vec4(167.779, 2752.408, 42.389, 90.0),
    vec4(167.259, 2757.363, 42.388, 90.0),

    vec4(2680.525, 3539.201, 50.833, 250.0),
    vec4(2678.846, 3534.310, 51.053, 250.0),
    vec4(2677.078, 3530.296, 51.274, 250.0),

    vec4(2317.904, 4842.192, 40.808, 136.0),
    vec4(2320.911, 4839.328, 40.808, 136.0),
    vec4(2323.156, 4835.910, 40.031, 136.0),

    vec4(77.757, 6310.854, 30.249, 210.0),
    vec4(81.974, 6313.414, 30.252, 210.0),
    vec4(85.709, 6315.646, 30.251, 210.0),

    vec4(1207.744, 1807.041, 77.055, 200.0),
    vec4(1210.701, 1808.070, 77.283, 200.0),
    vec4(1213.742, 1809.094, 77.527, 200.0),

    vec4(2762.657, 1347.459, 23.524, 270.0),
    vec4(2762.686, 1344.378, 23.524, 270.0),
    vec4(2762.672, 1341.206, 23.524, 270.0),

    vec4(-145.206, -2216.815, 6.812, 0.0),
    vec4(-142.055, -2216.878, 6.812, 0.0),
    vec4(-138.906, -2216.846, 6.812, 0.0),

    vec4(-1740.827, 6519.064, 15.739, 165.0),
    vec4(-1737.774, 6518.221, 15.739, 165.0),
    vec4(-1734.617, 6517.438, 15.739, 165.0),

    vec4(-870.070, 6705.465, 2.418, 270.0),
    vec4(-870.055, 6702.244, 2.418, 270.0),
    vec4(-870.034, 6699.108, 2.418, 270.0)
}

Rewards = {
    { item = "black_cash", minAmount = 22000, maxAmount = 30000, chance = 0.25, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },

    { item = "new_weed_pooch", minAmount = 8, maxAmount = 14, chance = 0.12, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "new_opium_pooch", minAmount = 6, maxAmount = 10, chance = 0.12, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "new_meth_pooch", minAmount = 4, maxAmount = 8, chance = 0.08, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "new_coke_pooch", minAmount = 4, maxAmount = 8, chance = 0.12, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },

    { item = "weapon_machinepistol", minAmount = 1, maxAmount = 1, chance = 0.01, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "weapon_pistol50", minAmount = 1, maxAmount = 1, chance = 0.03, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },

    { item = "robbed_ring", minAmount = 4, maxAmount = 4, chance = 0.01, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "robbed_watch", minAmount = 1, maxAmount = 1, chance = 0.01, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "robbed_gold_necklace", minAmount = 1, maxAmount = 1, chance = 0.01, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },

    { item = "pistol_clip", minAmount = 4, maxAmount = 6, chance = 0.1, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "smg_clip", minAmount = 4, maxAmount = 6, chance = 0.06, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "rifle_clip", minAmount = 2, maxAmount = 4, chance = 0.03, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
    { item = "shotgun_clip", minAmount = 2, maxAmount = 4, chance = 0.03, propFull = "m24_1_prop_m24_1_carrier_cargo_04b_s", propEmpty = "prop_pallet_01a" },
}

Minigame = {
    greenMin = 0.35,
    greenMax = 0.65,
    heatRate = 0.18,
    coolRate = 0.22,
    safeRequiredMs = 14000,
    safeDrainRate = 4.0,
    perturbIntervalMin = 300,
    perturbIntervalMax = 1200,
    perturbMin = 0.2,
    perturbMax = 4.0,
    perturbLerp = 9.0,
}
