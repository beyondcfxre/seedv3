--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Mansion1 = {
    interiorId = 304385,

    Ipl = {
        Exterior = {
            ipl = {
                "m25_2_ch2_04_mansion_interior_a",
                "m25_2_ch2_04_mansion_interior_b",
                "m25_2_ch2_04_mansion_interior_c",
                "apa_ch2_04_mansion_shared",
                "apa_ch2_04_mansion_private",
                "apa_ch2_04_mansion_furniture",
                "apa_ch2_04_mansion_firepit",
                "apa_ch2_04_mansion_railings_p",
                "m25_2_east_mansion_gym",
                "m25_2_east_dog_house",
                "m25_2_mansion_props",
                "hei_ch1_roads_mansion",
                "apa_ch2_04_mansion_shared_distantlights",
                "apa_ch2_04_mansion_shared_lodlights"
            },

            Load = function()
                m.EnableIpl(m.Mansion1.Ipl.Exterior.ipl, true)
            end,
            Remove = function()
                m.EnableIpl(m.Mansion1.Ipl.Exterior.ipl, false)
            end
        }
    },

    Style = {
        cali = {
            "set_style_cali",
            "set_elev_cali",
            "set_art_coastal",
            "set_trophy_planter",
            "set_shelving_planter"
        },
        loft = {
            "set_style_loft",
            "set_elev_loft",
            "set_art_loft",
            "set_loft_trophy_planter",
            "set_loft_shelving_planter"
        },
        holly = {
            "set_style_holly",
            "set_elev_holly",
            "set_art_regency",
            "set_reg_shelving_planter",
            "set_reg_trophy_planter"
        },

        Set = function(style, refresh)
            m.Mansion1.Style.Clear(refresh)

            m.SetIplPropState(m.Mansion1.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.Mansion1.interiorId, {
                m.Mansion1.Style.cali,
                m.Mansion1.Style.loft,
                m.Mansion1.Style.holly
            }, false, refresh)
        end
    },

    Tint = {
        cream = 0,
        mint = 1,
        lavender = 2,
        salmon = 3,

        SetColor = function(color, refresh)
            m.SetIplPropState(m.Mansion1.interiorId, "set_style_cali_tint", true, refresh)
            SetInteriorEntitySetColor(m.Mansion1.interiorId, "set_style_cali_tint", color)
        end
    },

    Wallpaper = {
        rustic = "set_wallpaper_rustic",
        deco = "set_wallpaper_deco",
        coastal = "set_wallpaper_coastal",
        subtle = "set_wallpaper_subtle",
        safari = "set_wallpaper_safari",
        popart = "set_wallpaper_popart",

        Set = function(wallpaper, refresh)
            m.Mansion1.Wallpaper.Clear(refresh)

            m.SetIplPropState(m.Mansion1.interiorId, wallpaper, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.Mansion1.interiorId, {
                m.Mansion1.Wallpaper.rustic,
                m.Mansion1.Wallpaper.deco,
                m.Mansion1.Wallpaper.coastal,
                m.Mansion1.Wallpaper.subtle,
                m.Mansion1.Wallpaper.safari,
                m.Mansion1.Wallpaper.popart
            }, false, refresh)
        end
    },

    Decorations = {
        xmas = "set_xmas",
        halloween = "set_halloween",
        lunar = "set_lunar",
        birthday = "set_birthday",

        Set = function(decorations, refresh)
            m.Mansion1.Decorations.Clear(refresh)

            m.SetIplPropState(m.Mansion1.interiorId, decorations, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.Mansion1.interiorId, {
                m.Mansion1.Decorations.xmas,
                m.Mansion1.Decorations.halloween,
                m.Mansion1.Decorations.lunar,
                m.Mansion1.Decorations.birthday
            }, false, refresh)
        end
    },

    Assistant = {
        og = "set_ai_tablets_01",
        haviland = "set_ai_tablets_02",
        angel = "set_ai_tablets_03",

        Set = function(assistant, refresh)
            m.Mansion1.Assistant.Clear(refresh)

            m.SetIplPropState(m.Mansion1.interiorId, assistant, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.Mansion1.interiorId, {
                m.Mansion1.Assistant.angel,
                m.Mansion1.Assistant.haviland,
                m.Mansion1.Assistant.og
            }, false, refresh)
        end
    },

    Details = {
        cat = "set_pet_cat",
        bowl = "set_pet_dog",
        poster = "set_michael_poster",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.Mansion1.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.Mansion1.Ipl.Exterior.Load()

        m.Mansion1.Style.Set(m.Mansion1.Style.cali, false)
        m.Mansion1.Wallpaper.Set(m.Mansion1.Wallpaper.deco, false)
        m.Mansion1.Tint.SetColor(m.Mansion1.Tint.cream, false)

        m.Mansion1.Assistant.Set(m.Mansion1.Assistant.angel, false)
        m.Mansion1.Details.Enable(m.Mansion1.Details.cat, true, false)
        m.Mansion1.Details.Enable(m.Mansion1.Details.bowl, true, false)

        RefreshInterior(m.Mansion1.interiorId)
    end
}