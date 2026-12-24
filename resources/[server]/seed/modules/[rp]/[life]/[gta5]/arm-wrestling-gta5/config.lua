--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.AttachmentModel = `proair_hoc_puck`
CFG.NbRounds = 10

CFG.Zones = {
    { coords = vec3(1116.5148, -3153.2751, -37.569) },

    { coords = vec3(1003.2322, -3165.7361, -34.5976) },

    { coords = vec3(1443.340332, -2219.010254, 60.348946) },

    { coords = vec3(-82.4445, -1327.78, 28.7965) },

    { coords = vec3(901.9729, -172.1309, 73.5662) },

    { coords = vec3(369.092, -2445.45, 5.51899) },

    { coords = vec3(1221.22, 2726.06, 37.5038) },

    { coords = vec3(1051.675171, 2663.610107, 39.026268) },

    { coords = vec3(270.225, 2603.96, 44.2309) },

    { coords = vec3(-191.917, 6273.26, 30.9709) },

    { coords = vec3(1685.72, 4970.39, 42.096) },

    { coords = vec3(2340.87, 3130.47, 47.6839) },
    {
        coords = vec3(967.4034, -140.4057, 74.405),
        spawn = true
    },
    {
        coords = vec3(984.4632, -110.9891, 74.189),
        spawn = true
    },
    {
        coords = vec3(241.4432, -771.9510, 30.7289),
        spawn = true
    },
}

CFG.PropModel = {
    `prop_arm_wrestle_01`,
    `bkr_prop_clubhouse_arm_wrestle_02a`,
}

Modules.Get("arm-wrestling-gta5"):CFG(CFG)