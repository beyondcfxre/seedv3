--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.CayoPericoNightclub = {
    interiorId = 281089,

    Ipl = {
        Posters = {
            palmstraxx = "h4_clubposter_palmstraxx",
            moodymann = "h4_clubposter_moodymann",
            keinemusik = "h4_clubposter_keinemusik",

            Enable = function(poster, state)
                m.EnableIpl(poster, state)
            end
        }
    },

    Security = {
        security = "int01_ba_security_upgrade",

        Enable = function(state, refresh)
            m.SetIplPropState(m.CayoPericoNightclub.interiorId, m.CayoPericoNightclub.Security.security, state, refresh)
        end
    },

    Speakers = {
        basic = "int01_ba_equipment_setup",
        upgrade = {
            "int01_ba_equipment_setup",
            "int01_ba_equipment_upgrade"
        },

        Set = function(speakers, refresh)
            m.CayoPericoNightclub.Speakers.Clear(false)

            m.SetIplPropState(m.CayoPericoNightclub.interiorId, speakers, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.CayoPericoNightclub.interiorId, {
                m.CayoPericoNightclub.Speakers.basic,
                m.CayoPericoNightclub.Speakers.upgrade
            }, false, refresh)
        end
    },

    Podium = {
        podium = "int01_ba_style02_podium",

        Enable = function(state, refresh)
            m.SetIplPropState(m.CayoPericoNightclub.interiorId, m.CayoPericoNightclub.Podium.podium, state, refresh)
        end
    },

    Turntables = {
        style01 = "int01_ba_dj01",
        style02 = "int01_ba_dj02",
        style03 = "int01_ba_dj03",
        style04 = "int01_ba_dj04",
        style05 = "int01_ba_dj_palms_trax",
        style06 = "int01_ba_dj_keinemusik",
        style07 = "int01_ba_dj_moodyman",

        Set = function(style, refresh)
            m.CayoPericoNightclub.Turntables.Clear(false)

            m.SetIplPropState(m.CayoPericoNightclub.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            for key, value in pairs(m.CayoPericoNightclub.Turntables) do
                if type(value) == "string" then
                    m.SetIplPropState(m.CayoPericoNightclub.interiorId, value, false, refresh)
                end
            end
        end
    },

    Bar = {
        bar = "int01_ba_bar_content",

        Enable = function(state, refresh)
            m.SetIplPropState(m.CayoPericoNightclub.interiorId, m.CayoPericoNightclub.Bar.bar, state, refresh)
        end
    },

    Screen = {
        front = "int01_ba_lights_screen",
        back = "int01_ba_screen",

        Enable = function(screen, state, refresh)
            m.SetIplPropState(m.CayoPericoNightclub.interiorId, screen, state, refresh)
        end
    },

    Lights = {
        Droplets = {
            style01 = "dj_01_lights_01",
            style02 = "dj_02_lights_01",
            style03 = "dj_03_lights_01",
            style04 = "dj_04_lights_01",

            Set = function(lights, refresh)
                m.CayoPericoNightclub.Lights.Droplets.Clear(false)

                m.SetIplPropState(m.CayoPericoNightclub.interiorId, lights, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.CayoPericoNightclub.interiorId, {
                    m.CayoPericoNightclub.Lights.Droplets.style01,
                    m.CayoPericoNightclub.Lights.Droplets.style02,
                    m.CayoPericoNightclub.Lights.Droplets.style03,
                    m.CayoPericoNightclub.Lights.Droplets.style04
                }, false, refresh)
            end
        },

        Neons = {
            style01 = "dj_01_lights_02",
            style02 = "dj_02_lights_02",
            style03 = "dj_03_lights_02",
            style04 = "dj_04_lights_02",

            Set = function(lights, refresh)
                m.CayoPericoNightclub.Lights.Neons.Clear(false)

                m.SetIplPropState(m.CayoPericoNightclub.interiorId, lights, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.CayoPericoNightclub.interiorId, {
                    m.CayoPericoNightclub.Lights.Neons.style01,
                    m.CayoPericoNightclub.Lights.Neons.style02,
                    m.CayoPericoNightclub.Lights.Neons.style03,
                    m.CayoPericoNightclub.Lights.Neons.style04
                }, false, refresh)
            end
        },

        Bands = {
            style01 = "dj_01_lights_03",
            style02 = "dj_02_lights_03",
            style03 = "dj_03_lights_03",
            style04 = "dj_04_lights_03",

            Set = function(lights, refresh)
                m.CayoPericoNightclub.Lights.Bands.Clear(false)

                m.SetIplPropState(m.CayoPericoNightclub.interiorId, lights, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.CayoPericoNightclub.interiorId, {
                    m.CayoPericoNightclub.Lights.Bands.style01,
                    m.CayoPericoNightclub.Lights.Bands.style02,
                    m.CayoPericoNightclub.Lights.Bands.style03,
                    m.CayoPericoNightclub.Lights.Bands.style04
                }, false, refresh)
            end
        },

        Lasers = {
            style01 = "dj_01_lights_04",
            style02 = "dj_02_lights_04",
            style03 = "dj_03_lights_04",
            style04 = "dj_04_lights_04",

            Set = function(lights, refresh)
                m.CayoPericoNightclub.Lights.Lasers.Clear(false)

                m.SetIplPropState(m.CayoPericoNightclub.interiorId, lights, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.CayoPericoNightclub.interiorId, {
                    m.CayoPericoNightclub.Lights.Lasers.style01,
                    m.CayoPericoNightclub.Lights.Lasers.style02,
                    m.CayoPericoNightclub.Lights.Lasers.style03,
                    m.CayoPericoNightclub.Lights.Lasers.style04
                }, false, refresh)
            end
        },

        Clear = function(refresh)
            m.CayoPericoNightclub.Lights.Droplets.Clear(refresh)
            m.CayoPericoNightclub.Lights.Neons.Clear(refresh)
            m.CayoPericoNightclub.Lights.Bands.Clear(refresh)
            m.CayoPericoNightclub.Lights.Lasers.Clear(refresh)
        end
    },

    LoadDefault = function()
        m.CayoPericoNightclub.Security.Enable(true, false)
        m.CayoPericoNightclub.Speakers.Set(m.CayoPericoNightclub.Speakers.basic, false)
        m.CayoPericoNightclub.Podium.Enable(true, false)
        m.CayoPericoNightclub.Turntables.Set(m.CayoPericoNightclub.Turntables.style01, false)
        m.CayoPericoNightclub.Bar.Enable(true, false)
        m.CayoPericoNightclub.Screen.Enable(m.CayoPericoNightclub.Screen.front, true, false)
        m.CayoPericoNightclub.Lights.Lasers.Set(m.CayoPericoNightclub.Lights.Lasers.style04, false)

        m.CayoPericoNightclub.Ipl.Posters.Enable(m.CayoPericoNightclub.Ipl.Posters.palmstraxx, true)
        m.CayoPericoNightclub.Ipl.Posters.Enable(m.CayoPericoNightclub.Ipl.Posters.moodymann, true)
        m.CayoPericoNightclub.Ipl.Posters.Enable(m.CayoPericoNightclub.Ipl.Posters.keinemusik, true)

        RefreshInterior(m.CayoPericoNightclub.interiorId)
    end
}