--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.SummerCarrier = {
    ipl = {
        "m24_1_carrier",
        "m24_1_carrier_int1",
        "m24_1_carrier_int2",
        "m24_1_carrier_int3",
        "m24_1_carrier_int4",
        "m24_1_carrier_int5",
        "m24_1_carrier_int6",
        "m24_1_carrier_ladders"
    },

    Enable = function(state)
        m.EnableIpl(m.SummerCarrier.ipl, state)
    end,

    LoadDefault = function()
        m.SummerCarrier.Enable(true)
    end
}