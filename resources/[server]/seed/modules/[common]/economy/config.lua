--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local AmountType = AmountType

if CHECK_SERVER_ID("unity_london_wl") then
    Multiplier = {
        [AmountType.MIXED] = 0.1,
        [AmountType.LIFE_COSTS] = 0.1,
        [AmountType.LEGAL_EARNINGS] = 0.1,
        [AmountType.ILLEGAL_EARNINGS] = 0.1
    }
elseif CHECK_SERVER(eServerType.HURRICANE) then
    Multiplier = {
        [AmountType.MIXED] = 0.0125,
        [AmountType.LIFE_COSTS] = 0.05,
        [AmountType.LEGAL_EARNINGS] = 0.0125,
        [AmountType.ILLEGAL_EARNINGS] = 0.0125
    }
else
    Multiplier = {
        [AmountType.MIXED] = 1.0,
        [AmountType.LIFE_COSTS] = 1.0,
        [AmountType.LEGAL_EARNINGS] = 1.0,
        [AmountType.ILLEGAL_EARNINGS] = 1.0
    }
end
