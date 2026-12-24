--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Scenes = {
    [E.POB.LosSantos] = {
        kind = 'plane',
        caption = 'Los Santos',
        voice = 'intro_voice_ls.ogg',
        voiceLength = 14.54,
        model = 'jet',
        playerOnBoard = false,
        runway = {
            origin = vec3(-940.040, -3371.750, 12.940),
            heading = 60.050,
            touchdown = 60.0,
            stop = 480.0,
            cameraSide = 1
        },
        approach = { distance = 650.0, height = 45.0, speed = 65.0, rollSpeed = 40.0 },
        arrival = {
            from = vec4(-1041.010, -2745.181, 20.359, 327.0),
            to = vec4(-1038.832, -2741.826, 19.169, 327.0)
        }
    },

    [E.POB.CayoPerico] = {
        kind = 'plane',
        caption = 'Cayo Perico',
        voice = 'intro_voice_cayo.ogg',
        voiceLength = 16.59,
        model = 'velum2',
        pilotModel = 'g_m_m_cartelguards_01',
        playerOnBoard = true,
        propellers = true,
        runway = {
            origin = vec3(3916.646, -4703.433, 3.000),
            heading = 290.021,
            touchdown = 440.0,
            stop = 560.0,
            cameraSide = 1
        },
        approach = { distance = 400.0, height = 28.0, speed = 38.0 }
    },

    [E.POB.SandyShores] = {
        kind = 'train',
        caption = 'Sandy Shores',
        voice = 'intro_voice_sandy.ogg',
        voiceLength = 17.05,
        stop = vec3(1910.955, 3567.762, 37.634),
        approach = vec3(1881.070, 3550.580, 37.658),
        openingCamera = vec3(1911.950, 3536.010, 49.634),
        openingLookAt = vec3(1845.935, 3530.380, 40.634)
    },

    [E.POB.PaletoBay] = {
        kind = 'train',
        caption = 'Paleto Bay',
        voice = 'intro_voice_paleto.ogg',
        voiceLength = 15.28,
        stop = vec3(174.543, 6352.838, 30.747),
        approach = vec3(200.790, 6367.540, 30.743),
        openingCamera = vec3(199.811, 6348.653, 43.747),
        openingLookAt = vec3(244.339, 6391.934, 33.747)
    }
}

CFG.TrainModels = { `sloco`, `scab`, `rest`, `coal`, `metrotrain` }

CFG.Tour = {
    videos = { 'https://cdn.slanting.io/global/unityrp/introduction/tour.webm?v=2' },
    music = 'tour_music.ogg',
    musicVolume = 0.8,
    barMs = 60000 / 112 * 4,
    firstBarMs = 10,
    endCam = { coords = vec3(844.704, 1278.257, 386.576), rot = vec3(-10.0, 0.0, 139.758) },
    endBar = 22,
    fadeMs = 500,
    endFadeMs = 1500,
    minShowMs = 2000,
    fov = 50.0,
    travel = 6.0,

    shots = {
        { bar = 0, coords = vec4(1628.6038, 3395.2568, 98.0582, 342.5549), pitch = -12.0, travel = 18.0 },
        { bar = 3.25, coords = vec4(1633.0443, 3791.4116, 35.1195, 127.0981), pitch = -2.0 },
        { bar = 8, coords = vec4(96.2766, -469.0398, 44.6152, 17.8289), pitch = -2.0 },
        { bar = 13, coords = vec4(723.9170, -735.1310, 28.2150, 179.5611), pitch = -2.0 },
        { bar = 17.25, coords = vec4(-1004.5551, -1125.6843, 6.2417, 28.0296), pitch = -2.0 }
    }
}

CFG.Guides = {
    [E.POB.LosSantos] = {
        path = 'intro_lsia',
        jobCenterCoords = vec2(-265.0, -963.0)
    },

    [E.POB.SandyShores] = {
        path = 'intro_sandy',
        jobCenterCoords = vec2(-265.0, -963.0)
    },

    [E.POB.PaletoBay] = {
        path = 'intro_paleto',
        jobCenterCoords = vec2(-265.0, -963.0)
    },

    [E.POB.CayoPerico] = {
        path = 'intro_cayo',
        jobCenterCoords = vec2(-265.0, -963.0)
    }
}

Modules.Get('introduction'):CFG(CFG)
