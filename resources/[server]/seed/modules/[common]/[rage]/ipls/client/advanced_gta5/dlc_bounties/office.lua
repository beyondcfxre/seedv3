--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.SummerOffice = {
    interiorId = 295425,

    Ipl = {
        Exterior = {
            ipl = {
                "m24_1_bailoffice_davis",
                "m24_1_bailoffice_delperro",
                "m24_1_bailoffice_missionrow",
                "m24_1_bailoffice_paletobay",
                "m24_1_bailoffice_vinewood"
            },

            Load = function()
                m.EnableIpl(m.SummerOffice.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.SummerOffice.Ipl.Exterior.ipl, false)
            end
        }
    },

    Style = {
        vintage = "set_style_01",
        patterns = "set_style_02",
        teak = "set_style_03",

        Set = function(style, refresh)
            m.SummerOffice.Style.Clear(false)

            m.SetIplPropState(m.SummerOffice.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SummerOffice.interiorId, {
                m.SummerOffice.Style.vintage,
                m.SummerOffice.Style.patterns,
                m.SummerOffice.Style.teak
            }, false, refresh)
        end
    },

    Desk = {
        files = "set_no_staff",
        computers = "set_staff_upgrade",

        Set = function(style, refresh)
            m.SummerOffice.Desk.Clear(false)

            m.SetIplPropState(m.SummerOffice.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SummerOffice.interiorId, {
                m.SummerOffice.Desk.files,
                m.SummerOffice.Desk.computers
            }, false, refresh)
        end
    },

    Gunsafe = {
        cabinet = "set_gunsafe_off",
        gunsafe = "set_gunsafe_on",

        Set = function(style, refresh)
            m.SummerOffice.Gunsafe.Clear(false)

            m.SetIplPropState(m.SummerOffice.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SummerOffice.interiorId, {
                m.SummerOffice.Gunsafe.cabinet,
                m.SummerOffice.Gunsafe.gunsafe
            }, false, refresh)
        end
    },

    Trophy = {
        plaque = "set_trophy_10x",
        badge = "set_trophy_24x",
        handcuffs = "set_trophy_100x",

        Enable = function(trophy, state, refresh)
            m.SetIplPropState(m.SummerOffice.interiorId, trophy, state, refresh)
        end
    },

    Plant = {
        plant = "set_new_plant",

        Enable = function(state, refresh)
            m.SetIplPropState(m.SummerOffice.interiorId, m.SummerOffice.Plant.plant, state, refresh)
        end
    },

    LoadDefault = function()
        m.SummerOffice.Ipl.Exterior.Load()

        m.SummerOffice.Style.Set(m.SummerOffice.Style.teak, false)
        m.SummerOffice.Desk.Set(m.SummerOffice.Desk.files, false)
        m.SummerOffice.Gunsafe.Set(m.SummerOffice.Gunsafe.cabinet, false)

        m.SummerOffice.Trophy.Enable(m.SummerOffice.Trophy.plaque, true, false)
        m.SummerOffice.Trophy.Enable(m.SummerOffice.Trophy.badge, true, false)
        m.SummerOffice.Trophy.Enable(m.SummerOffice.Trophy.handcuffs, true, false)

        m.SummerOffice.Plant.Enable(true, false)

        RefreshInterior(m.SummerOffice.interiorId)
    end
}