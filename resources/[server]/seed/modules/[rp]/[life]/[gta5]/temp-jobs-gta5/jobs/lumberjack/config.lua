--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = Modules.Get('temp-jobs-gta5'):CFG()

CFG.TreesBlip = {
    sprite = 143,
    name = i18n('tree_to_cut'),
    scale = 0.5,
    colour = 67
}

if PROJECT == 'rp:ninja' then
    CFG.Trees = {
        { coords = vec3(1522.757, 265.601, 584.567) },
        { coords = vec3(1523.187, 270.191, 584.574) },
        { coords = vec3(1528.387, 263.277, 584.379) },
        { coords = vec3(1533.344, 265.704, 584.296) },
        { coords = vec3(1530.785, 268.830, 584.437) },
        { coords = vec3(1528.840, 271.958, 584.651) },
        { coords = vec3(1528.660, 276.757, 584.642) },
        { coords = vec3(1535.617, 271.334, 584.298) },
        { coords = vec3(1540.441, 266.463, 584.252) },
        { coords = vec3(1537.477, 274.479, 584.354) },
        { coords = vec3(1539.048, 277.699, 584.312) },
        { coords = vec3(1536.179, 281.628, 584.638) },
        { coords = vec3(1542.549, 285.836, 584.317) },
        { coords = vec3(1545.242, 276.052, 584.430) },
        { coords = vec3(1544.905, 272.462, 584.292) },
        { coords = vec3(1549.893, 276.886, 584.296) },
        { coords = vec3(1552.436, 271.844, 584.575) },
        { coords = vec3(1552.600, 279.375, 584.284) },
        { coords = vec3(1549.419, 283.631, 584.277) },
        { coords = vec3(1555.422, 282.118, 584.270) },
        { coords = vec3(1558.435, 278.624, 584.286) },
        { coords = vec3(1557.433, 272.715, 584.401) },
        { coords = vec3(1553.626, 288.966, 584.248) }
    }

    CFG.TreesModels = {
        `spruce_1`
    }

    CFG.TreeChoppingDuration = 20000
    CFG.WoodLogReward = 50
    CFG.TreeChoppedStateDuration = 4 * 60 * 1000
else
    CFG.Trees = {
        { coords = vector3(-470.424, 5488.009, 83.021) },
        { coords = vector3(-463.941, 5485.057, 82.852) },
        { coords = vector3(-466.295, 5480.992, 83.437) },
        { coords = vector3(-464.559, 5476.145, 83.324) },
        { coords = vector3(-475.502, 5477.229, 84.327) },
        { coords = vector3(-484.298, 5475.786, 83.220) },
        { coords = vector3(-489.138, 5478.108, 82.074) },
        { coords = vector3(-491.690, 5473.768, 81.751) },
        { coords = vector3(-494.790, 5467.276, 80.947) },
        { coords = vector3(-498.486, 5468.582, 79.789) },
        { coords = vector3(-502.295, 5473.722, 78.336) },
        { coords = vector3(-506.693, 5471.651, 76.927) },
        { coords = vector3(-510.446, 5465.943, 75.835) },
        { coords = vector3(-512.377, 5459.975, 75.288) },
        { coords = vector3(-517.112, 5464.008, 73.752) },
        { coords = vector3(-501.038, 5462.117, 78.902) },
        { coords = vector3(-503.850, 5456.578, 77.723) },
        { coords = vector3(-499.100, 5452.872, 78.835) },
        { coords = vector3(-493.594, 5454.568, 80.283) },
        { coords = vector3(-486.104, 5456.396, 81.956) },
        { coords = vector3(-483.952, 5463.148, 83.011) },
        { coords = vector3(-478.079, 5461.567, 83.584) },
        { coords = vector3(-497.265, 5475.690, 79.974) }
    }

    CFG.TreesModels = {
        `prop_tree_cedar_s_01`
    }

    CFG.TreeChoppingDuration = 20000
    CFG.WoodLogReward = 1100
    CFG.TreeChoppedStateDuration = 4 * 60 * 1000
end