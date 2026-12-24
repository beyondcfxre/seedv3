--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ZancudoGates = {
    Gates = {
        Open = function()
            m.EnableIpl("CS3_07_MPGates", false)
        end,
        Close = function()
            m.EnableIpl("CS3_07_MPGates", true)
        end,
    },

    LoadDefault = function()
        m.ZancudoGates.Gates.Open()
    end
}
