--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Ranges = {}

if HAS_ASSET('tstudio_mrpd') then
    local WALL_LEFT_X <const> = 458.755
    local WALL_RIGHT_X <const> = 467.985
    local FLOOR_Z <const> = 20.950
    local TARGET_HEADING <const> = 0.0

    CFG.Ranges[#CFG.Ranges + 1] = {
        center = vec3(463.370, -973.000, FLOOR_Z),
        promptOffset = vec3(0.72, -0.36, 0.25),
        lanes = {
            {
                terminal = vec3(460.758, -978.170, 22.000),
                firing = vec3(460.758, -978.800, FLOOR_Z),
                rest = vec3(WALL_LEFT_X, -974.800, FLOOR_Z),
                targets = {
                    vec4(460.758, -974.800, FLOOR_Z, TARGET_HEADING),
                    vec4(459.558, -970.800, FLOOR_Z, TARGET_HEADING),
                    vec4(461.958, -966.800, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(462.506, -978.170, 22.000),
                firing = vec3(462.590, -978.800, FLOOR_Z),
                rest = vec3(WALL_LEFT_X, -974.200, FLOOR_Z),
                targets = {
                    vec4(462.590, -974.200, FLOOR_Z, TARGET_HEADING),
                    vec4(461.390, -970.200, FLOOR_Z, TARGET_HEADING),
                    vec4(463.790, -966.200, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(464.254, -978.170, 22.000),
                firing = vec3(464.312, -978.800, FLOOR_Z),
                rest = vec3(WALL_RIGHT_X, -974.800, FLOOR_Z),
                targets = {
                    vec4(464.312, -974.800, FLOOR_Z, TARGET_HEADING),
                    vec4(463.112, -970.800, FLOOR_Z, TARGET_HEADING),
                    vec4(465.512, -966.800, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(466.001, -978.170, 22.000),
                firing = vec3(466.028, -978.800, FLOOR_Z),
                rest = vec3(WALL_RIGHT_X, -974.200, FLOOR_Z),
                targets = {
                    vec4(466.028, -974.200, FLOOR_Z, TARGET_HEADING),
                    vec4(464.828, -970.200, FLOOR_Z, TARGET_HEADING),
                    vec4(467.228, -966.200, FLOOR_Z, TARGET_HEADING),
                },
            },
        },
    }
end

if HAS_ASSET('shmann_vpd_fivem') then
    local FLOOR_Z <const> = 12.333
    local TARGET_HEADING <const> = 217.543

    CFG.Ranges[#CFG.Ranges + 1] = {
        center = vec3(-1086.122, -819.226, FLOOR_Z),
        lanes = {
            {
                terminal = vec3(-1088.136, -807.812, 13.383),
                firing = vec3(-1088.520, -807.313, FLOOR_Z),
                rest = vec3(-1084.693, -809.417, FLOOR_Z),
                targets = {
                    vec4(-1086.082, -810.484, FLOOR_Z, TARGET_HEADING),
                    vec4(-1082.693, -812.925, FLOOR_Z, TARGET_HEADING),
                    vec4(-1082.159, -817.559, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1089.389, -808.775, 13.383),
                firing = vec3(-1089.773, -808.276, FLOOR_Z),
                rest = vec3(-1084.328, -809.893, FLOOR_Z),
                targets = {
                    vec4(-1086.970, -811.923, FLOOR_Z, TARGET_HEADING),
                    vec4(-1083.581, -814.363, FLOOR_Z, TARGET_HEADING),
                    vec4(-1083.046, -818.997, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1090.650, -809.745, 13.383),
                firing = vec3(-1091.034, -809.245, FLOOR_Z),
                rest = vec3(-1083.962, -810.368, FLOOR_Z),
                targets = {
                    vec4(-1087.865, -813.368, FLOOR_Z, TARGET_HEADING),
                    vec4(-1084.476, -815.808, FLOOR_Z, TARGET_HEADING),
                    vec4(-1083.942, -820.442, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1091.974, -810.762, 13.383),
                firing = vec3(-1092.358, -810.263, FLOOR_Z),
                rest = vec3(-1083.596, -810.844, FLOOR_Z),
                targets = {
                    vec4(-1088.824, -814.861, FLOOR_Z, TARGET_HEADING),
                    vec4(-1085.435, -817.302, FLOOR_Z, TARGET_HEADING),
                    vec4(-1084.900, -821.936, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1093.350, -811.819, 13.383),
                firing = vec3(-1093.734, -811.320, FLOOR_Z),
                rest = vec3(-1095.968, -818.082, FLOOR_Z),
                targets = {
                    vec4(-1091.296, -814.491, FLOOR_Z, TARGET_HEADING),
                    vec4(-1087.907, -816.932, FLOOR_Z, TARGET_HEADING),
                    vec4(-1087.373, -821.566, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1094.750, -812.896, 13.383),
                firing = vec3(-1095.134, -812.396, FLOOR_Z),
                rest = vec3(-1095.603, -818.558, FLOOR_Z),
                targets = {
                    vec4(-1092.331, -816.044, FLOOR_Z, TARGET_HEADING),
                    vec4(-1088.942, -818.484, FLOOR_Z, TARGET_HEADING),
                    vec4(-1088.408, -823.118, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-1096.190, -814.002, 13.383),
                firing = vec3(-1096.574, -813.503, FLOOR_Z),
                rest = vec3(-1095.237, -819.033, FLOOR_Z),
                targets = {
                    vec4(-1093.405, -817.626, FLOOR_Z, TARGET_HEADING),
                    vec4(-1090.016, -820.066, FLOOR_Z, TARGET_HEADING),
                    vec4(-1089.482, -824.700, FLOOR_Z, TARGET_HEADING),
                },
            },
        },
    }
end

if HAS_ASSET('hn_pb_sheriff') then
    local FLOOR_Z <const> = 25.579
    local TARGET_HEADING <const> = 225.0

    CFG.Ranges[#CFG.Ranges + 1] = {
        center = vec3(-442.796, 6019.411, FLOOR_Z),
        lanes = {
            {
                terminal = vec3(-443.499, 6024.788, 26.429),
                firing = vec3(-443.945, 6025.234, FLOOR_Z),
                rest = vec3(-440.725, 6022.797, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-441.116, 6022.405, FLOOR_Z, TARGET_HEADING),
                    vec4(-438.995, 6020.284, FLOOR_Z, TARGET_HEADING),
                    vec4(-436.874, 6018.162, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-444.419, 6023.869, 26.429),
                firing = vec3(-444.864, 6024.314, FLOOR_Z),
                rest = vec3(-440.300, 6022.373, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-441.611, 6021.062, FLOOR_Z, TARGET_HEADING),
                    vec4(-439.490, 6018.940, FLOOR_Z, TARGET_HEADING),
                    vec4(-437.369, 6016.819, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-445.355, 6022.932, 26.429),
                firing = vec3(-445.801, 6023.377, FLOOR_Z),
                rest = vec3(-439.876, 6021.948, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-442.124, 6019.700, FLOOR_Z, TARGET_HEADING),
                    vec4(-440.003, 6017.579, FLOOR_Z, TARGET_HEADING),
                    vec4(-437.881, 6015.458, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-446.292, 6021.995, 26.429),
                firing = vec3(-446.738, 6022.440, FLOOR_Z),
                rest = vec3(-446.183, 6017.339, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-443.909, 6019.612, FLOOR_Z, TARGET_HEADING),
                    vec4(-441.788, 6017.491, FLOOR_Z, TARGET_HEADING),
                    vec4(-439.667, 6015.369, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-447.212, 6021.076, 26.429),
                firing = vec3(-447.657, 6021.521, FLOOR_Z),
                rest = vec3(-445.759, 6016.914, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-444.404, 6018.269, FLOOR_Z, TARGET_HEADING),
                    vec4(-442.283, 6016.147, FLOOR_Z, TARGET_HEADING),
                    vec4(-440.162, 6014.026, FLOOR_Z, TARGET_HEADING),
                },
            },
            {
                terminal = vec3(-448.131, 6020.157, 26.429),
                firing = vec3(-448.576, 6020.602, FLOOR_Z),
                rest = vec3(-445.334, 6016.490, FLOOR_Z),
                moveDistance = 0.5,
                targets = {
                    vec4(-444.899, 6016.925, FLOOR_Z, TARGET_HEADING),
                    vec4(-442.778, 6014.804, FLOOR_Z, TARGET_HEADING),
                    vec4(-440.657, 6012.682, FLOOR_Z, TARGET_HEADING),
                },
            },
        },
    }
end

CFG.TerminalRadius = 0.6
CFG.TerminalDistance = 1.75
CFG.StandHalfWidth = 0.87
CFG.LaneRadius = 1.5
CFG.DefaultMoveDistance = 0.6
CFG.WatchRadius = 30.0
CFG.WatchHeight = 6.0

CFG.Weapons = {
    "weapon_combatpistol",
}

CFG.TargetProps = {
    carriage = "unity_shooting_target_carriage",
    board = "unity_shooting_target",
    pivotHeight = 0.44,
}

CFG.DeployMs = 3000

CFG.TurnMs = 300

CFG.ZonePoints = {
    head = 200,
    ring_x = 200,
    ring_9 = 180,
    ring_8 = 160,
    ring_7 = 140,
    body = 100,
}
CFG.CivilianPenalty = 150

CFG.TargetRings = {
    { id = "ring_x", a = 0.054, b = 0.084 },
    { id = "ring_9", a = 0.103, b = 0.162 },
    { id = "ring_8", a = 0.153, b = 0.239 },
    { id = "ring_7", a = 0.206, b = 0.321 },
}
CFG.TargetFaces = {
    threat = {
        head = { x = 0.002, z = 1.226, radiusX = 0.102, radiusZ = 0.120 },
        rings = { x = -0.008, z = 0.695 },
        figure = {
            { -0.019, 1.342 }, { -0.065, 1.317 }, { -0.089, 1.284 }, { -0.089, 1.206 }, { -0.098, 1.175 }, { -0.07, 1.101 },
            { -0.097, 1.051 }, { -0.148, 1.027 }, { -0.183, 1.03 }, { -0.227, 1.015 }, { -0.256, 0.964 }, { -0.279, 0.875 },
            { -0.28, 0.848 }, { -0.264, 0.806 }, { -0.247, 0.786 }, { -0.201, 0.758 }, { -0.194, 0.703 }, { -0.231, 0.445 },
            { -0.188, 0.405 }, { -0.2, 0.323 }, { -0.204, 0.167 }, { 0.237, 0.163 }, { 0.229, 0.315 }, { 0.21, 0.404 },
            { 0.24, 0.433 }, { 0.203, 0.673 }, { 0.206, 0.741 }, { 0.213, 0.751 }, { 0.234, 0.754 }, { 0.263, 0.771 },
            { 0.282, 0.838 }, { 0.243, 0.988 }, { 0.229, 1.006 }, { 0.193, 1.024 }, { 0.189, 1.047 }, { 0.199, 1.057 },
            { 0.241, 1.069 }, { 0.249, 1.113 }, { 0.233, 1.135 }, { 0.174, 1.119 }, { 0.132, 1.123 }, { 0.115, 1.104 },
            { 0.108, 1.079 }, { 0.088, 1.075 }, { 0.08, 1.099 }, { 0.097, 1.147 }, { 0.102, 1.197 }, { 0.092, 1.213 },
            { 0.086, 1.287 }, { 0.05, 1.328 }, { 0.012, 1.343 },
        },
    },
    civilian = {
        head = { x = -0.001, z = 1.243, radiusX = 0.099, radiusZ = 0.104 },
        rings = { x = -0.010, z = 0.696 },
        figure = {
            { -0.011, 1.345 }, { -0.064, 1.318 }, { -0.087, 1.267 }, { -0.098, 1.195 }, { -0.084, 1.153 }, { -0.065, 1.132 },
            { -0.071, 1.072 }, { -0.094, 1.046 }, { -0.189, 1.023 }, { -0.209, 0.983 }, { -0.221, 0.909 }, { -0.226, 0.792 },
            { -0.202, 0.742 }, { -0.231, 0.567 }, { -0.26, 0.531 }, { -0.28, 0.455 }, { -0.288, 0.363 }, { -0.265, 0.326 },
            { -0.189, 0.316 }, { -0.18, 0.307 }, { -0.162, 0.163 }, { -0.028, 0.163 }, { -0.012, 0.297 }, { 0.001, 0.307 },
            { 0.012, 0.302 }, { 0.028, 0.165 }, { 0.154, 0.164 }, { 0.195, 0.401 }, { 0.185, 0.528 }, { 0.221, 0.563 },
            { 0.191, 0.65 }, { 0.176, 0.725 }, { 0.188, 0.735 }, { 0.227, 0.724 }, { 0.25, 0.727 }, { 0.273, 0.754 },
            { 0.279, 0.792 }, { 0.223, 0.971 }, { 0.18, 1.037 }, { 0.151, 1.1 }, { 0.146, 1.129 }, { 0.091, 1.133 },
            { 0.083, 1.14 }, { 0.096, 1.204 }, { 0.083, 1.287 }, { 0.054, 1.33 },
        },
    },
}

CFG.Difficulties = {
    {
        id = "fixed",
        icon = "target",
        duration = 30,
        multiplier = 1.0,
        lifetimeMs = 2500,
        gapMs = 500,
    },
    {
        id = "moving",
        icon = "move-horizontal",
        duration = 45,
        multiplier = 1.25,
        lifetimeMs = 2800,
        gapMs = 500,
        moveSpeed = 1.5,
    },
    {
        id = "civilians",
        icon = "users",
        duration = 60,
        multiplier = 1.5,
        lifetimeMs = 2500,
        gapMs = 400,
        moveSpeed = 1.5,
        civilianChance = 0.3,
    },
}

CFG.PreparationMs = 1500
CFG.CountdownSteps = 3

CFG.MinReactionMs = 80
CFG.LateHitToleranceMs = 500
CFG.FinishGraceMs = 1000

CFG.LeaderboardSize = 10

Modules.Get("shooting-range-gta5"):CFG(CFG)
