--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ArenaWarWorkshop = {
    interiorId = 272897,
    Ipl = {
        ipl = "xs_arena_interior_mod_2",

        Load = function()
            m.EnableIpl(m.ArenaWarWorkshop.Ipl.ipl, true)
        end,

        Remove = function()
            m.EnableIpl(m.ArenaWarWorkshop.Ipl.ipl, false)
        end
    },
    Base = {
        base = "set_int_mod2_b_tint",

        Enable = function(state, refresh)
            m.SetIplPropState(m.ArenaWarWorkshop.interiorId, m.ArenaWarWorkshop.Base.base, state, refresh)
        end,

        Tint = {
            gray = 1,
            pink = 2,
            black = 3,
            white = 4,
            green = 5,
            purple = 6,
            cream = 7,
            darkblue = 8,
            lightblue = 9,


            SetColor = function(color)
                SetInteriorEntitySetColor(m.ArenaWarWorkshop.interiorId, "set_int_mod2_b_tint", color)
            end
        },
    },
    Level = {
        level1 = "set_int_mod2_b1",
        level2 = "set_int_mod2_b2",

        Set = function(level, refresh)
            m.ArenaWarWorkshop.Level.Clear(false)
            m.SetIplPropState(m.ArenaWarWorkshop.interiorId, level, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarWorkshop.interiorId, {
                m.ArenaWarWorkshop.Level.level1,
                m.ArenaWarWorkshop.Level.level2
            }, false, refresh)
        end
    },
    Style = {
        style1 = "set_mod2_style_01",
        style2 = "set_mod2_style_02",
        style3 = "set_mod2_style_03",
        style4 = "set_mod2_style_04",
        style5 = "set_mod2_style_05",
        style6 = "set_mod2_style_06",
        style7 = "set_mod2_style_07",
        style8 = "set_mod2_style_08",
        style9 = "set_mod2_style_09",

        Set = function(style, refresh)
            m.ArenaWarWorkshop.Style.Clear(false)
            m.SetIplPropState(m.ArenaWarWorkshop.interiorId, style, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarWorkshop.interiorId, {
                m.ArenaWarWorkshop.Style.style1,
                m.ArenaWarWorkshop.Style.style2,
                m.ArenaWarWorkshop.Style.style3,
                m.ArenaWarWorkshop.Style.style4,
                m.ArenaWarWorkshop.Style.style5,
                m.ArenaWarWorkshop.Style.style6,
                m.ArenaWarWorkshop.Style.style7,
                m.ArenaWarWorkshop.Style.style8,
                m.ArenaWarWorkshop.Style.style9
            }, false, refresh)
        end
    },
    LoadDefault = function()
        m.ArenaWarWorkshop.Ipl.Load()
        m.ArenaWarWorkshop.Base.Enable(true, false)

        RefreshInterior(m.ArenaWarWorkshop.interiorId)
    end
}