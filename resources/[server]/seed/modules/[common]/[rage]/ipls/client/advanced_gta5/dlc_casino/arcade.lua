--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DiamondArcade = {
    interiorId = 278273,

    Style = {
        derelict = {
            "entity_set_arcade_set_derelict",
            "entity_set_arcade_set_derelict_carpet",
            "entity_set_arcade_set_derelict_clean_up"
        },
        normal = "entity_set_constant_geometry",

        Set = function(style, refresh)
            m.DiamondArcade.Style.Clear(false)

            m.SetIplPropState(m.DiamondArcade.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, {
                m.DiamondArcade.Style.derelict,
                m.DiamondArcade.Style.normal
            }, false, refresh)
        end
    },

    Ceiling = {
        flat = "entity_set_arcade_set_ceiling_flat",
        mirror = "entity_set_arcade_set_ceiling_mirror",
        beams = "entity_set_arcade_set_ceiling_beams",

        Set = function(ceiling, refresh)
            m.DiamondArcade.Ceiling.Clear(false)

            m.SetIplPropState(m.DiamondArcade.interiorId, ceiling, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, {
                m.DiamondArcade.Ceiling.flat,
                m.DiamondArcade.Ceiling.mirror,
                m.DiamondArcade.Ceiling.beams
            }, false, refresh)
        end
    },

    Mural = {
        edgy = "entity_set_mural_option_01",
        stripes = "entity_set_mural_option_02",
        kawaii = "entity_set_mural_option_03",
        thought = "entity_set_mural_option_04",
        forever = "entity_set_mural_option_05",
        wireframed = "entity_set_mural_option_06",
        colors = "entity_set_mural_option_07",
        realm = "entity_set_mural_option_08",

        Set = function(mural, refresh)
            m.DiamondArcade.Mural.Clear(false)

            m.SetIplPropState(m.DiamondArcade.interiorId, mural, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, {
                m.DiamondArcade.Mural.edgy,
                m.DiamondArcade.Mural.stripes,
                m.DiamondArcade.Mural.kawaii,
                m.DiamondArcade.Mural.thought,
                m.DiamondArcade.Mural.forever,
                m.DiamondArcade.Mural.wireframed,
                m.DiamondArcade.Mural.colors,
                m.DiamondArcade.Mural.realm
            }, false, refresh)
        end
    },

    Floor = {
        proper = "entity_set_floor_option_01",
        scale = "entity_set_floor_option_02",
        rainbow = "entity_set_floor_option_03",
        lab = "entity_set_floor_option_04",
        intergalactic = "entity_set_floor_option_05",
        stars = "entity_set_floor_option_06",
        playthings = "entity_set_floor_option_07",
        thunderclap = "entity_set_floor_option_08",

        Set = function(floor, refresh)
            m.DiamondArcade.Floor.Clear(false)

            m.SetIplPropState(m.DiamondArcade.interiorId, floor, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, {
                m.DiamondArcade.Floor.proper,
                m.DiamondArcade.Floor.scale,
                m.DiamondArcade.Floor.rainbow,
                m.DiamondArcade.Floor.lab,
                m.DiamondArcade.Floor.intergalactic,
                m.DiamondArcade.Floor.stars,
                m.DiamondArcade.Floor.playthings,
                m.DiamondArcade.Floor.thunderclap
            }, false, refresh)
        end
    },

    Trophy = {
        claw = "entity_set_arcade_set_trophy_claw",
        love = "entity_set_arcade_set_trophy_love",
        teller = "entity_set_arcade_set_trophy_teller",
        gunner = "entity_set_arcade_set_trophy_gunner",
        king = "entity_set_arcade_set_trophy_king",
        racer = "entity_set_arcade_set_trophy_racer",
        patriot = "entity_set_arcade_set_trophy_patriot",
        monkey = "entity_set_arcade_set_trophy_monkey",
        brawler = "entity_set_arcade_set_trophy_brawler",
        retro = "entity_set_arcade_set_trophy_retro",
        cabs = "entity_set_arcade_set_trophy_cabs",
        strife = "entity_set_arcade_set_trophy_strife",

        Enable = function(trophy, state, refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, trophy, state, refresh)
        end
    },

    Plushie = {
        purple = "entity_set_plushie_01",
        green = "entity_set_plushie_02",
        blue = "entity_set_plushie_03",
        orange = "entity_set_plushie_04",
        yellow = "entity_set_plushie_05",
        red = "entity_set_plushie_06",
        princess = "entity_set_plushie_07",
        wasabi = "entity_set_plushie_08",
        master = "entity_set_plushie_09",

        Enable = function(plushie, state, refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, plushie, state, refresh)
        end
    },

    Details = {
        tv = "entity_set_big_screen",
        screens = "entity_set_screens",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.DiamondArcade.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.DiamondArcade.Style.Set(m.DiamondArcade.Style.normal, false)
        m.DiamondArcade.Ceiling.Set(m.DiamondArcade.Ceiling.flat, false)
        m.DiamondArcade.Mural.Set(m.DiamondArcade.Mural.forever, false);
        m.DiamondArcade.Floor.Set(m.DiamondArcade.Floor.proper, false)

        m.DiamondArcade.Trophy.Enable(m.DiamondArcade.Trophy.claw, true, false)
        m.DiamondArcade.Trophy.Enable(m.DiamondArcade.Trophy.teller, true, false)
        m.DiamondArcade.Trophy.Enable(m.DiamondArcade.Trophy.gunner, true, false)
        m.DiamondArcade.Trophy.Enable(m.DiamondArcade.Trophy.brawler, true, false)
        m.DiamondArcade.Trophy.Enable(m.DiamondArcade.Trophy.cabs, true, false)

        m.DiamondArcade.Plushie.Enable(m.DiamondArcade.Plushie.purple, true, false)
        m.DiamondArcade.Plushie.Enable(m.DiamondArcade.Plushie.princess, true, false)
        m.DiamondArcade.Plushie.Enable(m.DiamondArcade.Plushie.wasabi, true, false)
        m.DiamondArcade.Plushie.Enable(m.DiamondArcade.Plushie.master, true, false)

        m.DiamondArcade.Details.Enable(m.DiamondArcade.Details.tv, true, false)
        m.DiamondArcade.Details.Enable(m.DiamondArcade.Details.screens, true, false)

        RefreshInterior(m.DiamondArcade.interiorId)
    end
}