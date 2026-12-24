--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MoneyCarwash = {
    interiorId = 298497,

    Ipl = {
        Exterior = {
            ipl = "m25_1_carwash",

            Load = function()
                m.EnableIpl(m.MoneyCarwash.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.MoneyCarwash.Ipl.Exterior.ipl, false)
            end
        }
    },

    Style = {
        default = "set_carwash_tints",

        Set = function(style, refresh)
            m.MoneyCarwash.Style.Clear(refresh)

            m.SetIplPropState(m.MoneyCarwash.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MoneyCarwash.interiorId, m.MoneyCarwash.Style.default, false, refresh)
        end
    },

    LoadDefault = function()
        m.MoneyCarwash.Ipl.Exterior.Load()

        m.MoneyCarwash.Style.Set(m.MoneyCarwash.Style.default, false)

        RefreshInterior(m.MoneyCarwash.interiorId)
    end
}