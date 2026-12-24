--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.FuelCanLitters = 20
CFG.LiterPrice = 20

CFG.TimeToRefuelALitter = 350

CFG.JerrycanContainerPrice = 0

CFG.HoseMaxLength = 7.0

CFG.HoseRope = {
    sections = 12,
    radius = 0.018,
    texture = 'rope',
    normalMap = 'rope_n',
    uvScale = vec2(1.0, 8.775),
    specular = { fresnel = 0.97, falloff = 30.0, intensity = 0.2 },
    bumpiness = 0.0,
    colour = 0x00141414
}
CFG.NozzleReach = 1.8
CFG.PlugReach = 1.4
CFG.ReturnDelay = 45000
CFG.MaxSessionDuration = 120000

CFG.RipFee = 2000

CFG.RipPriceMultiplier = 3

CFG.DroppedNozzleLifetime = 60000
CFG.RipNotificationIcon = 'CHAR_MP_MECHANIC'

CFG.RipEffects = {
    pump = {
        { asset = 'core', name = 'ent_sht_petrol', scale = 1.5 },
        { asset = 'core', name = 'exp_hydrant', scale = 0.12, colour = vec3(0.85, 0.6, 0.1) }
    },
    vehicle = {
        { asset = 'core', name = 'mel_carmetal', scale = 1.2 },
        { asset = 'core', name = 'ent_dst_metal_frag', scale = 0.8 }
    }
}

CFG.RipSounds = {
    { name = 'GOLF_BALL_IMPACT_FLAG_MASTER', set = '' }
}

CFG.NozzleModel = `prop_cs_fuel_nozle`
CFG.JerrycanModel = `prop_jerrycan_01a`
CFG.BatteryModel = `prop_battery_02`

CFG.NozzleHand = {
    bone = 0x49D9,
    offset = vec3(0.13, 0.04, 0.01),
    rotation = vec3(-42.0, -115.0, -63.42),
    rotOrder = 0
}

CFG.NozzleHosePoint = vec3(0.0, -0.033, -0.195)

CFG.NozzleOnVehicle = { offset = vec3(-0.2, -0.15, 0.25), rotation = vec3(0.0, 0.0, 270.0) }

CFG.JerrycanFade = { out = 600, hidden = 500, back = 500 }

CFG.PumpGeometry = {
    Default = {
        sides = 2,
        nozzle = vec3(-0.342, 0.339, 0.716),
        screen = vec3(0.022, 0.206, 1.653),
        facing = 0.0,
        can = vec4(0.746, -0.054, 0.0, 90.0),
        battery = vec4(1.009, -0.054, 0.0, 0.0)
    },

    prop_gas_pump_old2 = {
        nozzle = vec3(-0.518, -0.005, 1.081)
    },

    prop_gas_pump_old3 = {
        sides = 1,
        nozzle = vec3(-0.518, -0.005, 1.081)
    },

    prop_vintage_pump = {
        nozzle = vec3(-0.326, -0.035, 1.000)
    },

    tstudio_mrpd_asset_gas_pump = {
        sides = 4,
        nozzle = vec3(0.5, -0.33, 1.3),
        screen = vec3(0.0, -0.372, 1.676),
        facing = 180.0,
        nozzle3 = vec3(-0.5, -0.33, 1.3),
        screen3 = vec3(0.0, -0.372, 1.676),
        facing3 = 180.0,
        nozzle4 = vec3(0.5, 0.33, 1.3),
        screen4 = vec3(0.0, 0.372, 1.676),
        facing4 = 0.0,
        display = { width = 0.7, height = 0.39 },
        can = vec4(1.4, 0.3, 0.0, 90.0),
        battery = vec4(-1.3, 0.3, 0.0, 0.0)
    }
}

CFG.PumpDisplay = { width = 0.7, height = 0.35, range = 12.0 }

CFG.PumpModels = {
    `prop_gas_pump_1d`,
    `prop_gas_pump_1a`,
    `prop_gas_pump_1b`,
    `prop_gas_pump_1c`,
    `prop_gas_pump_old2`,
    `prop_gas_pump_old3`,
    `prop_vintage_pump`,
    1767019582,
    `tstudio_mrpd_asset_gas_pump`
}

CFG.BlipInfos = {
    default = {
        sprite = 361,
        name = i18n('gas_station'),
        colour = 36
    },
    boats = {
        sprite = 427,
        name = i18n('boats_gas_station'),
        colour = 54
    },
    planes = {
        sprite = 251,
        name = i18n('planes_gas_station'),
        colour = 0
    },
    helicopters = {
        sprite = 43,
        name = i18n('helicopters_gas_station'),
        colour = 21
    }
}

if MAP == 'gta5' then
    CFG.Zones = {
        { coords = vec3(49.4187, 2778.793, 58.043) },
        { coords = vec3(263.894, 2606.463, 44.983) },
        { coords = vec3(1207.260, 2660.175, 37.899) },
        { coords = vec3(2538.299, 2615.613, 37.065) },
        { coords = vec3(2679.858, 3263.946, 55.240) },
        { coords = vec3(2005.055, 3773.887, 32.403) },
        { coords = vec3(1687.156, 4929.392, 42.078) },
        { coords = vec3(1701.314, 6416.028, 32.763) },
        { coords = vec3(179.857, 6602.839, 31.868) },
        { coords = vec3(-94.4619, 6419.594, 31.489) },
        { coords = vec3(-2554.996, 2334.40, 33.078) },
        { coords = vec3(-1800.375, 803.661, 138.651) },
        { coords = vec3(-1437.622, -276.747, 46.207) },
        { coords = vec3(-2096.243, -320.286, 13.168) },
        { coords = vec3(-724.619, -935.1631, 19.213) },
        { coords = vec3(-526.019, -1211.003, 18.184) },
        { coords = vec3(-70.2148, -1761.792, 29.534) },
        { coords = vec3(265.648, -1261.309, 29.292) },
        { coords = vec3(819.653, -1028.846, 26.403) },
        { coords = vec3(1208.951, -1402.567, 35.224) },
        { coords = vec3(1181.381, -330.847, 69.316) },
        { coords = vec3(620.843, 269.100, 103.089) },
        { coords = vec3(2581.321, 362.039, 108.468) },

        { coords = vec3(-801.006, -1507.842, 0.030), boats = true },
        { coords = vec3(-803.487, -1501.317, 0.030), boats = true },

        { coords = vec3(5.985, -2784.819, 0.919), boats = true },
        { coords = vec3(5.985, -2770.929, 0.919), boats = true },

        { coords = vec3(1337.098, 4218.219, 30.050), boats = true },
        { coords = vec3(1322.839, 4221.219, 30.050), boats = true },

        { coords = vec3(2133.384, 4809.798, 40.196), planes = true },

        { coords = vec3(1737.204, 3236.362, 40.738), planes = true },

        { coords = vec3(-1229.625, -2877.264, 12.945), planes = true },

        { coords = vec3(1770.241, 3239.716, 41.127), helicopters = true },

        { coords = vec3(-1112.407, -2883.893, 12.946), helicopters = true },
    }

    if HAS_ASSET('uj_cayoPerico') then
        table.insert(CFG.Zones, { coords = vec3(4892.68, -5173.03, -1.47), boats = true })
        table.insert(CFG.Zones, { coords = vec3(4893.07, -5164.02, -1.47), boats = true })
        table.insert(CFG.Zones, { coords = vec3(5145.950, -4646.444, 0.0), boats = true })
        table.insert(CFG.Zones, { coords = vec3(5130.53, -5203.60, 2.82) })
    end

    if HAS_ASSET('amb-roxwood-map2') then
        table.insert(CFG.Zones, { coords = vec3(-3106.831, 7150.014, 42.706), helicopters = true })
        table.insert(CFG.Zones, { coords = vec3(-3243.204, 7442.658, 43.513), planes = true })
    end

    if HAS_ASSET('map4all-ron') then
        table.insert(CFG.Zones, { coords = vec3(177.082, -1555.722, 28.320) })
    end

    if HAS_ASSET('cfx-gabz-ottos') then
        table.insert(CFG.Zones, { coords = vec3(798.92, -792.55, 26.2) })
    end

    if HAS_ASSET('soloty-long-beach') then
        table.insert(CFG.Zones, { coords = vec3(-1181.900, -1390.952, 3.737) })
    end

    if not HAS_ASSET('cfx-mxc-drivein') then
        table.insert(CFG.Zones, { coords = vec3(-319.81, -1471.17, 30.55) })
    end

    if not HAS_ASSET('kiiya_r68_diner_p') then
        table.insert(CFG.Zones, { coords = vec3(1039.958, 2671.134, 39.550) })
    end

    CFG.SpawnedPumps = {
        { model = `prop_vintage_pump`, coords = vector4(5130.074, -5203.502, 1.825, 0.0) }
    }

    if HAS_ASSET('amb-roxwood-map') then
        table.insert(CFG.Zones, { coords = vec3(-491.81, 7567.28, 6.41) })
        table.insert(CFG.Zones, { coords = vec3(-1228.94, 6916.13, 20.47) })
    end

    if HAS_ASSET('cfx-mb3d_flywheels') then
        table.insert(CFG.Zones, { coords = vec3(1786.180, 3330.689, 40.388) })
    end

    if HAS_ASSET('agea59_archippelles') then
        table.insert(CFG.Zones, { coords = vec3(-12367.783, 3985.462, 2.723) })
        table.insert(CFG.Zones, { coords = vec3(-12973.797, 2991.561, 2.168) })
        table.insert(CFG.Zones, { coords = vec3(-11901.069, 1911.289, 3.323) })
        table.insert(CFG.Zones, { coords = vec3(-11790.787, 4568.902, 2.723) })

        table.insert(CFG.Zones, { coords = vec3(-11232.139, 1855.712, 0.389), boats = true })
        table.insert(CFG.Zones, { coords = vec3(-13258.698, 2351.442, 0.125), boats = true })

        table.insert(CFG.Zones, { coords = vec3(-12358.616, 2877.984, 2.160), helicopters = true })
        table.insert(CFG.Zones, { coords = vec3(-12379.499, 2941.613, 2.245), planes = true })

    end

    if HAS_ASSET('amb-roxwood-map2') then
        table.insert(CFG.Zones, { coords = vec3(-2745.129, 7034.342, 27.644) })
        table.insert(CFG.Zones, { coords = vec3(-3276.933, 6179.107, 12.651) })
    end

    if CHECK_SERVER(eServerType.HURRICANE) then
        table.insert(CFG.Zones, { coords = vec3(1578.541, 3750.370, 33.750) })
        table.insert(CFG.Zones, { coords = vec3(1687.662, 4929.487, 41.078) })
        table.insert(CFG.Zones, { coords = vec3(-2095.158, -319.118, 11.772) })
        table.insert(CFG.Zones, { coords = vec3(1180.584, -328.739, 68.121) })
        table.insert(CFG.Zones, { coords = vec3(1209.125, 2660.546, 36.812) })
    end
elseif MAP == 'london' then
    CFG.Zones = {
        { coords = vec3(-750.115, 227.167, 5.519) },
        { coords = vec3(1447.821, 1574.799, 4.265) },
        { coords = vec3(-1452.164, 1263.093, 6.848) },
    }

    CFG.SpawnedPumps = {
        { model = `prop_gas_pump_1d`, coords = vector4(-366.542, -285.329, 4.798, 240.960) }
    }
end

CFG.DisabledGasStations = {}

Modules.Get("gas-stations-gta5"):CFG(CFG)