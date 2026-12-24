--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DrugWarsGarage = {
    interiorId = 290561,

    Ipl = {
        Exterior = {
            ipl = "xm3_garage_fix",

            Load = function()
                m.EnableIpl(m.DrugWarsGarage.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.DrugWarsGarage.Ipl.Exterior.ipl, false)
            end
        }
    },

    Banner = {
        model = `ss1_13_clth_ss1_13`,
        position = vector3(-277.1116, 281.5493, 98.6691),

        Hide = function()
            local pos = m.DrugWarsGarage.Banner.position
            CreateModelHide(pos.x, pos.y, pos.z, 10.0, m.DrugWarsGarage.Banner.model, true)
        end,
        Restore = function()
            local pos = m.DrugWarsGarage.Banner.position
            RemoveModelHide(pos.x, pos.y, pos.z, 10.0, m.DrugWarsGarage.Banner.model, false)
        end
    },

    Numbering = {
        none = "",
        level1 = "entity_set_numbers_01",
        level2 = "entity_set_numbers_02",
        level3 = "entity_set_numbers_03",
        level4 = "entity_set_numbers_04",
        level5 = "entity_set_numbers_05",

        Set = function(num, refresh)
            m.DrugWarsGarage.Numbering.Clear(false)

            if num ~= "" then
                m.SetIplPropState(m.DrugWarsGarage.interiorId, num, true, refresh)
            else
                if refresh then
                    RefreshInterior(m.DrugWarsGarage.interiorId)
                end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DrugWarsGarage.interiorId, {
                m.DrugWarsGarage.Numbering.level1,
                m.DrugWarsGarage.Numbering.level2,
                m.DrugWarsGarage.Numbering.level3,
                m.DrugWarsGarage.Numbering.level4,
                m.DrugWarsGarage.Numbering.level5
            }, false, refresh)
        end
    },

    Style = {
        immaculate = "entity_set_shell_01",
        industrial = "entity_set_shell_02",
        indulgent = "entity_set_shell_03",

        Set = function(style, refresh)
            m.DrugWarsGarage.Style.Clear(false)

            m.SetIplPropState(m.DrugWarsGarage.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DrugWarsGarage.interiorId, {
                m.DrugWarsGarage.Style.immaculate,
                m.DrugWarsGarage.Style.industrial,
                m.DrugWarsGarage.Style.indulgent
            }, false, refresh)
        end
    },

    Tint = {
        white = 1,
        gray = 2,
        black = 3,
        purple = 4,
        orange = 5,
        yellow = 6,
        blue = 7,
        red = 8,
        green = 9,
        lightBlue = 10,
        lightRed = 11,
        lightGreen = 12,

        SetColor = function(color, refresh)
            m.SetIplPropState(m.DrugWarsGarage.interiorId, "entity_set_tint_01", true, refresh)
            SetInteriorEntitySetColor(m.DrugWarsGarage.interiorId, "entity_set_tint_01", color)
        end
    },

    LoadDefault = function()
        m.DrugWarsGarage.Ipl.Exterior.Load()
        m.DrugWarsGarage.Banner.Hide()

        m.DrugWarsGarage.Numbering.Set(m.DrugWarsGarage.Numbering.level1, false)
        m.DrugWarsGarage.Style.Set(m.DrugWarsGarage.Style.immaculate, false)
        m.DrugWarsGarage.Tint.SetColor(m.DrugWarsGarage.Tint.white, false)

        RefreshInterior(m.DrugWarsGarage.interiorId)
    end
}
