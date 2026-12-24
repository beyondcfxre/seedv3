--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MoneyOffice = {
    interiorId = 298753,

    Ipl = {
        Exterior = {
            ipl = {
                "m25_1_helitours",
                "m25_1_smokeonthewater"
            },

            Load = function()
                m.EnableIpl(m.MoneyOffice.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.MoneyOffice.Ipl.Exterior.ipl, false)
            end
        }
    },

    Style = {
        heli = {
            "set_heli",
            "set_heli_tint"
        },
        smoke = {
            "set_smoke",
            "set_smoke_tint"
        },

        Set = function(style, refresh)
            m.MoneyOffice.Style.Clear(refresh)

            m.SetIplPropState(m.MoneyOffice.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MoneyOffice.interiorId, {
                m.MoneyOffice.Style.heli,
                m.MoneyOffice.Style.smoke
            }, false, refresh)
        end
    },

    LoadDefault = function()
        m.MoneyOffice.Ipl.Exterior.Load()

        m.MoneyOffice.Style.Set(m.MoneyOffice.Style.heli, false)

        RefreshInterior(m.MoneyOffice.interiorId)
    end
}