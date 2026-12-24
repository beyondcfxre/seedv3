--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')

m.Ram = {
    model = `unity_ram`,
    dict = 'unity@ram',
    clips = {
        carry = 'carry',
        readyIn = 'ready_in',
        swing = 'swing',
        punch = 'punch',
        readyOut = 'ready_out'
    },
    impactTime = 0.667,
    impactOffset = vec3(-0.77, 0.38, -0.07),
    readyOffset = vec3(-0.51, 0.36, -0.08)
}
