--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MoneyConstruction = {
    Vinewood = {
        ipl = "m25_1_ch2_04_construction",

        Enable = function(state)
            m.EnableIpl(m.MoneyConstruction.Vinewood.ipl, state)
        end
    },

    Rockford = {
        ipl = "m25_1_cs1_06e_construction",

        Enable = function(state)
            m.EnableIpl(m.MoneyConstruction.Rockford.ipl, state)
        end
    },

    LoadDefault = function()
        m.MoneyConstruction.Vinewood.Enable(true)
        m.MoneyConstruction.Rockford.Enable(true)
    end
}