--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}
SetSchemaCFG('police', CFG)

CFG.BallisticEnabled = IS_PROJECT_ATTRIBUTE('wl') or CHECK_SERVER_ID("unity_legacy")

CFG.WeaponLicenseCooldownDuration = 14 * 24 * 60 * 60
CFG.VehicleInfoTabletDuration = 6000

CFG.EmergencyAlertDuration = 20 * 1000
CFG.EmergencyAlertTitleMaxChars = 80
CFG.EmergencyAlertTextMaxChars = 200
CFG.EmergencyAlertCooldown = 5 * 60

CFG.SpawnableObjects = {
    { model = `p_ld_stinger_s`,      labelKey = 'spikestrips', itemName = 'harrow',       everyoneCanDelete = false, stinger = true, realPolice = true, fromMenu = false },
    { model = `prop_roadcone02a`,    labelKey = 'cone',        everyoneCanDelete = false, stinger = false,           fromMenu = true },
    { model = `prop_barrier_work05`, labelKey = 'barrier',     everyoneCanDelete = false, stinger = false,           fromMenu = true },
}

CFG.GunShotAlertDuration = 5 * 60 * 1000
CFG.GunShotAlertChance = 4
CFG.GunShotAlertBlipColour = 73

if MAP == 'london' then
    CFG.Armories = {
        {
            coords = vector4(-797.312, 1361.558, 5.952, 111.151),
            gunPreviewCoords = vector3(-796.455, 1360.546, 5.952),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'mtp',
        }
    }

    CFG.Helicopters = {
        ['mtp'] = { model = `polmav`, livery = 0 }
    }
else
    CFG.Armories = {
        {
            cayo = true,
            coords = vector4(4969.936, -5279.927, 5.293, 180.230),
            gunPreviewCoords = vector3(4968.419, -5279.926, 5.293),
            npcModel = `u_m_y_mani`,
            parentSociety = 'cayo_army',
        },
        {
            coords = vector4(1838.21, 2577.71, 44.88, 264.19),
            gunPreviewCoords = vector3(1836.78, 2578.22, 45.88),
            npcModel = `s_m_m_marine_01`,
            parentSociety = 'prison',
        },
        {
            coords = vector4(3086.961, 5462.972, 22.639, 113.524),
            gunPreviewCoords = vector3(3082.624, 5466.018, 22.589),
            npcModel = `mp_s_m_armoured_01`,
            parentSociety = 'security',
        }
    }

    if HAS_ASSET('kiiya_vwpd') then
        table.insert(CFG.Armories, {
            coords = vector4(606.671, 4.576, 86.802, 322.682),
            gunPreviewCoords = vector3(603.803, 2.771, 86.802),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('cfx-nteam-mrpd') then
        table.insert(CFG.Armories, {
            coords = vector4(458.491, -980.735, 29.250, 171.458),
            gunPreviewCoords = vector3(458.269, -978.179, 29.250),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if CHECK_SERVER_ID("unity_legacy") then
        table.insert(CFG.Armories, {
            coords = vector4(-934.525, -2056.712, 8.380, 41.793),
            gunPreviewCoords = vector3(-934.525, -2054.712, 8.380),
            npcModel = `mp_s_m_armoured_01`,
            parentSociety = 'security'
        })

        table.insert(CFG.Armories, {
            coords = vector4(-582.315, -627.015, 26.468, 0.0),
            gunPreviewCoords = vector3(-583.962, -626.478, 26.468),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

        table.insert(CFG.Armories, {
            coords = vector4(-1036.760, -818.590, 9.952, 135.373),
            gunPreviewCoords = vector3(-1035.760, -818.590, 9.952),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })
    end

    if HAS_ASSET('amb-roxwood-map') then
        table.insert(CFG.Armories, {
            coords = vector4(-448.757, 7105.531, 21.384, 105.913),
            gunPreviewCoords = vector3(-448.540, 7101.710, 21.384),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('kiiya_mrpd') then
        table.insert(CFG.Armories, {
            coords = vector4(455.296, -998.539, 29.711, 357.340),
            gunPreviewCoords = vector3(453.746, -999.300, 29.711),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('cfx-mxc-fib') then
        table.insert(CFG.Armories, {
            coords = vector4(1057.973, -2395.726, 29.394, 260.685),
            gunPreviewCoords = vector3(1058.703, -2393.739, 29.394),
            npcModel = `s_m_m_highsec_01`,
            parentSociety = 'sabp'
        })

    end

    if HAS_ASSET('sj_sab') then
        table.insert(CFG.Armories, {
            coords = vector4(1567.292, 814.177, 76.210, 331.682),
            gunPreviewCoords = vector3(1568.902, 813.117, 76.210),
            npcModel = `csb_prolsec`,
            parentSociety = 'sabp'
        })

    end

    if HAS_ASSET("map_sj_sabp_east") then
        table.insert(CFG.Armories, {
            coords = vector4(-3105.537, 1731.516, 37.413, 202.341),
            gunPreviewCoords = vector3(-3105.616, 1730.203, 37.413),
            npcModel = `mp_s_m_armoured_01`,
            parentSociety = 'sabp',
        })

    end

    if HAS_ASSET('map_vespucci_pd') then
        table.insert(CFG.Armories, {
            coords = vector4(-1099.92, -824.76, 13.28, -140.0),
            gunPreviewCoords = vector3(-1100.73, -825.24, 13.28),
            npcModel = `s_f_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('hn_pb_sheriff') then
        table.insert(CFG.Armories, {
            coords = vector4(-450.450, 6022.065, 25.579, 281.738),
            gunPreviewCoords = vector3(-445.312, 6026.613, 25.579),
            npcModel = `s_f_y_sheriff_01`,
            parentSociety = 'bcso'
        })

    end

    if HAS_ASSET('shmann_vpd_fivem') then
        table.insert(CFG.Armories, {
            coords = vector4(-1099.937, -806.281, 12.336, 335.795),
            gunPreviewCoords = vector3(-1098.917, -801.110, 12.336),
            npcModel = `s_f_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('as_bobcat') then
        table.insert(CFG.Armories, {
            coords = vector4(737.922, -1363.589, 26.116, 351.137),
            gunPreviewCoords = vector3(740.373, -1365.021, 26.116),
            npcModel = `mp_s_m_armoured_01`,
            parentSociety = 'security'
        })

    end

    if HAS_ASSET('molo_lspdhq') or HAS_ASSET('hc_molo_lspdhq') then
        table.insert(CFG.Armories, {
            coords = vector4(78.292, -365.258, 40.332, 186.846),
            gunPreviewCoords = vector3(79.436, -363.593, 40.332),
            npcModel = `s_f_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('hc_LSPDHQ') then
        table.insert(CFG.Armories, {
            coords = vector4(91.569, -420.609, 35.693, 70.380),
            gunPreviewCoords = vector3(89.087, -422.854, 35.693),
            npcModel = `s_f_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if HAS_ASSET('hc_police') then

    end

    if HAS_ASSET('hc_map4all-ss-sheriff-compatible') then
        table.insert(CFG.Armories, {
            coords = vector4(1836.246, 3684.836, 37.929, 253.385),
            gunPreviewCoords = vector3(1837.241, 3682.262, 37.929),
            npcModel = `s_f_y_sheriff_01`,
            parentSociety = 'bcso'
        })

    end

    if HAS_ASSET('hc_prompt_sandy_sheriff') then
        table.insert(CFG.Armories, {
            coords = vector4(1824.856, 3684.167, 33.405, 215.665),
            gunPreviewCoords = vector3(1826.090, 3684.333, 33.405),
            npcModel = `s_f_y_sheriff_01`,
            parentSociety = 'bcso'
        })

    end

    if HAS_ASSET('cfx-gabz-paletopd') then
        table.insert(CFG.Armories, {
            coords = vector4(-445.88, 6014.78, 36.0, -134.63),
            gunPreviewCoords = vector3(-446.378, 6014.206, 35.996),
            npcModel = `s_f_y_sheriff_01`,
            parentSociety = 'bcso'
        })

    end

    if HAS_ASSET('cfx_gn_sheriff_sandyshores') then
        table.insert(CFG.Armories, {
            coords = vector4(1833.153, 3696.073, 33.712, 223.492),
            gunPreviewCoords = vector3(1835.07, 3694.75, 33.70),
            npcModel = `s_m_y_ranger_01`,
            parentSociety = 'bcso'
        })

    end

    if HAS_ASSET('hc_grs_fib') then

    end

    if HAS_ASSET('map_fib') then
        table.insert(CFG.Armories, {
            coords = vector4(2522.71, -337.91, 100.89, 42.73),
            gunPreviewCoords = vector3(2523.45, -337.27, 100.88),
            npcModel = `s_m_m_fibsec_01`,
            parentSociety = 'fib'
        })

    end

    if HAS_ASSET('dept_of_justice') then
        table.insert(CFG.Armories, {
            coords = vector4(-540.26, -181.04, 37.22, 121.44),
            gunPreviewCoords = vector3(-540.88, -180.38, 37.22),
            parentSociety = 'defense',
            npcModel = `mp_g_m_pros_01`
        })

    end

    if HAS_ASSET('cfx_blaine_county_city_hall') then
        table.insert(CFG.Armories, {
            coords = vector4(352.16, 6611.52, 32.16, 81.66),
            gunPreviewCoords = vector3(352.18, 6609.91, 32.16),
            npcModel = `mp_g_m_pros_01`,
            parentSociety = 'defense'
        })

    end

    if HAS_ASSET('tm_g6') then
        table.insert(CFG.Armories, {
            coords = vector4(-226.12, -843.31, 29.68, 62.31),
            gunPreviewCoords = vector3(-225.61, -842.20, 29.68),
            npcModel = `mp_s_m_armoured_01`,
            parentSociety = 'security',
        })

    end

    if HAS_ASSET('tstudio_mrpd') then
        table.insert(CFG.Armories, {
            coords = vector4(467.800, -981.209, 20.950, 90.0),
            gunPreviewCoords = vector3(467.324, -979.753, 20.950),
            npcModel = `s_m_y_cop_01`,
            parentSociety = 'lspd'
        })

    end

    if CHECK_SERVER_ID("hurricane") then
        CFG.Armories = {}
    end

    CFG.Helicopters = {
        ['lspd'] = CHECK_SERVER_ID("unity_legacy") and { model = `mavericksasp`, livery = 0 } or { model = `polmav_killer`, livery = 0 },
        ['bcso'] = CHECK_SERVER_ID("unity_legacy") and { model = `mavericksasp`, livery = 0 } or { model = `polmav_killer`, livery = 2 },
        ['fib'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 5 } or { model = `polmav_killer`, livery = 5 },
        ['defense'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 6 } or { model = `polmav_killer`, livery = 6 },
        ['security'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 4 } or { model = `polmav_killer`, livery = 4 },
        ['cayo_army'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 3 } or { model = `polmav_killer`, livery = 3 },
        ['prison'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 7 } or { model = `polmav_killer`, livery = 7 },
        ['sabp'] = CHECK_SERVER_ID("unity_legacy") and { model = `polmav`, livery = 8 } or { model = `polmav_killer`, livery = 8 }
    }
end

CFG.PrivacyGlassSyncDistance = 15.0
CFG.PrivacyGlasses = {}

if HAS_ASSET('tstudio_mrpd') then
    table.insert(CFG.PrivacyGlasses, {
        id = "mrpd_observation",
        coords = vector3(470.95, -993.47, 23.27),
        rooms = {
            {
                coords = vector3(462.905, -989.516, 21.949),
                heading = 270.0,
                glasses = {
                    { coords = vector3(462.860, -990.625, 21.949), tintKey = "privacy_glass_door_tint", clearKey = "privacy_glass_door_clear", entitySetOn = "observation01_pv_on", entitySetOff = "observation01_pv_off" },
                    { coords = vector3(462.860, -988.290, 21.949), tintKey = "privacy_glass_window_tint", clearKey = "privacy_glass_window_clear", entitySetOn = "observation01_pvwindow_on", entitySetOff = "observation01_pvwindow_off" }
                }
            },
            {
                coords = vector3(462.930, -997.344, 21.949),
                heading = 270.0,
                glasses = {
                    { coords = vector3(462.860, -998.525, 21.949), tintKey = "privacy_glass_door_tint", clearKey = "privacy_glass_door_clear", entitySetOn = "observation02_pv_on", entitySetOff = "observation02_pv_off" },
                    { coords = vector3(462.860, -996.190, 21.949), tintKey = "privacy_glass_window_tint", clearKey = "privacy_glass_window_clear", entitySetOn = "observation02_pvwindow_on", entitySetOff = "observation02_pvwindow_off" }
                }
            },
            {
                coords = vector3(479.076, -997.398, 21.960),
                heading = 90.0,
                glasses = {
                    { coords = vector3(479.137, -996.175, 21.960), tintKey = "privacy_glass_door_tint", clearKey = "privacy_glass_door_clear", entitySetOn = "observation03_pv_on", entitySetOff = "observation03_pv_off" },
                    { coords = vector3(479.137, -998.510, 21.960), tintKey = "privacy_glass_window_tint", clearKey = "privacy_glass_window_clear", entitySetOn = "observation03_pvwindow_on", entitySetOff = "observation03_pvwindow_off" }
                }
            }
        }
    })
end

CFG.CasingDispersion = { -1.25, 1.25 }

CFG.GlobalCasingLimit = 500
CFG.MaxCasingsPerZone = 15
CFG.CasingZoneRadius = 200.0
CFG.CasingMode = "older"

CFG.PowderPlayerAnalyzeDuration = DEV and 1000 or 5000
CFG.PowderPlayerPositiveDuration = DEV and 15 or 60 * 60 * 1

CFG.AnalysisTime = DEV and 2500 or 5000

CFG.RadarModel = `bzzz_police_prop_radar_c`
CFG.RadarFineAmount = 2000
CFG.RadarMaxDistance = 50.0
CFG.RadarFlashOffset = vector3(-0.1, 0.5, 1.55)
CFG.RadarWhitelistedSchemas = {
    ["police"] = true,
    ["ambulance"] = true,
    ["government"] = true
}
