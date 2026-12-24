--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ChopShopSalvage = {
    interiorId = 293377,

    Ipl = {
        Exterior = {
            ipl = {
                "m23_2_sp1_03_reds",
                "m23_2_sc1_03_reds",
                "m23_2_id2_04_reds",
                "m23_2_cs1_05_reds",
                "m23_2_cs4_11_reds",
            },

            Load = function()
                m.EnableIpl(m.ChopShopSalvage.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.ChopShopSalvage.Ipl.Exterior.ipl, false)
            end
        }
    },

    Style = {
        basic = {
            "set_mechanic_basic",
            "set_safe_basic"
        },
        upgrade = {
            "set_mechanic_upgrade",
            "set_safe_upgrade"
        },

        Set = function(style, refresh)
            m.ChopShopSalvage.Style.Clear(false)

            m.SetIplPropState(m.ChopShopSalvage.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.ChopShopSalvage.interiorId, {
                m.ChopShopSalvage.Style.basic,
                m.ChopShopSalvage.Style.upgrade
            }, false, refresh)
        end
    },

    Lift1 = {
        down = "set_car_lift_01_down",
        up = "set_car_lift_01_up",

        Set = function(lift, refresh)
            m.ChopShopSalvage.Lift1.Clear(false)

            m.SetIplPropState(m.ChopShopSalvage.interiorId, lift, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.ChopShopSalvage.interiorId, {
                m.ChopShopSalvage.Lift1.down,
                m.ChopShopSalvage.Lift1.up
            }, false, refresh)
        end
    },

    Lift2 = {
        down = "set_car_lift_02_down",
        up = "set_car_lift_02_up",

        Set = function(lift, refresh)
            m.ChopShopSalvage.Lift2.Clear(false)

            m.SetIplPropState(m.ChopShopSalvage.interiorId, lift, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.ChopShopSalvage.interiorId, {
                m.ChopShopSalvage.Lift2.down,
                m.ChopShopSalvage.Lift2.up
            }, false, refresh)
        end
    },

    Tint = {
        gray = 1,
        red = 2,
        blue = 3,
        orange = 4,
        yellow = 5,
        green = 6,
        pink = 7,
        teal = 8,
        darkGray = 9,

        SetColor = function(color, refresh)
            m.SetIplPropState(m.ChopShopSalvage.interiorId, "set_tint_b", true, refresh)
            SetInteriorEntitySetColor(m.ChopShopSalvage.interiorId, "set_tint_b", color)
        end
    },

    LoadDefault = function()
        m.ChopShopSalvage.Ipl.Exterior.Load()

        m.ChopShopSalvage.Tint.SetColor(m.ChopShopSalvage.Tint.gray, false)
        m.ChopShopSalvage.Style.Set(m.ChopShopSalvage.Style.upgrade, false)

        m.ChopShopSalvage.Lift1.Set(m.ChopShopSalvage.Lift1.up, false)
        m.ChopShopSalvage.Lift2.Set(m.ChopShopSalvage.Lift2.up, false)

        RefreshInterior(m.ChopShopSalvage.interiorId)
    end
}