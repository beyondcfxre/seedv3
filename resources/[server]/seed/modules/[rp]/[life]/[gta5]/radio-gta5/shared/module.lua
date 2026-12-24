--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')
local CFG = m:CFG()

function m.FormatInputFrequency(mhz)
    return math.max(math.min(math.floor(mhz * 100 + 0.5), 9999), 1)
end

function m.FrequencyToString(mhz)
    local leftInt = math.floor(mhz / 100)
    local rightInt = mhz - (leftInt * 100)
    return ('%02d.%02d'):format(leftInt, rightInt)
end