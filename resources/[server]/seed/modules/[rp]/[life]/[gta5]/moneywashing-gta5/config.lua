--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.Slice = CHECK_SERVER_ID("unity_legacy") and 10000 or 1000
CFG.RemainingPercentage = 0.7

if IS_PROJECT_ATTRIBUTE('wl') then
    CFG.Spots = {}
elseif CHECK_SERVER_ID("unity_legacy") then
    CFG.Spots = {
        vec3(1404.621, -2089.980, 44.499),
    }
else
    CFG.Spots = {
        vec3(1746.274, -1605.903, 112.8)
    }
end

Modules.Get('moneywashing-gta5'):CFG(CFG)
