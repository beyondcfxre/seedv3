--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('speedcam')
local CFG <const> = {}

CFG.MinDistance = 100.0
CFG.DelayBetweenFlash = 15 * 1000

CFG.FlashSpeedingBills = {
    { max = 10, price = 50 },
    { max = 30, price = 100 },
    { max = 50, price = 180 },
    { max = 100, price = 350 },
    { max = 200, price = 600 },
}

CFG.Speedcams = {
    { model = 'prop_cctv_cam_04b', coords = vec3(-190.37, 6153.18, 44.79), rotation = vec3(0.0, 0.0, 220.0), speed = 100.0 },
    { model = 'prop_cctv_cam_04b', coords = vec3(2899.78, 4302.75, 67.17), rotation = vec3(0.0, 0.0, 290.0), speed = 200.0 },
    { model = 'prop_cctv_cam_04b', coords = vec3(1845.01, 3608.01, 43.44), rotation = vec3(0.0, 0.0, 35.0), speed = 150.0 },
    { model = 'prop_cctv_cam_04b', coords = vec3(538.71, 2672.06, 46.43), rotation = vec3(0.0, 0.0, 190.0), speed = 150.0 },
    { model = 'prop_cctv_cam_04b', coords = vec3(-2572.92, 3350.42, 21.02), rotation = vec3(0.0, 0.0, 167.0), speed = 200.0 },

    { model = 'prop_cctv_cam_04c', coords = vec3(1526.08, 799.71, 86.20), rotation = vec3(0.0, 0.0, -120.97), speed = 200.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(232.88, 210.84, 116.25), rotation = vec3(0.0, 0.0, 345), speed = 100.0 },
    { model = 'prop_cctv_cam_04b', coords = vec3(94.36, -971.56, 37.43), rotation = vec3(0.0, 0.0, 70), speed = 100.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(362.60, -352.99, 54.27), rotation = vec3(0.0, 0.0, 340), speed = 100.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(-892.98, -851.09, 25.57), rotation = vec3(0.0, 0.0, 200), speed = 100.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(-2517.33, -175.36, 28.81), rotation = vec3(357, 0.0, 335.5), speed = 200.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(-782.25, -131.336, 45.57), rotation = vec3(0.0, 0.0, -149), speed = 100.0 },
    { model = 'prop_cctv_cam_04c', coords = vec3(-499.05, -290.26, 39.79), rotation = vec3(0.0, 0.0, 205), speed = 100.0 },
}

CFG.AuthorizedSchemas = { 'police', 'ambulance', 'government' }

m:CFG(CFG)