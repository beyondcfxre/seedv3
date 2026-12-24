--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ArenaWarInterior = {
    interiorId = 272641,
    Ipl = {
        ipl = "xs_arena_interior_mod",

        Load = function()
            m.EnableIpl(m.ArenaWarInterior.Ipl.ipl, true)
        end,

        Remove = function()
            m.EnableIpl(m.ArenaWarInterior.Ipl.ipl, false)
        end
    },
    Shell = {
        shell = "set_int_mod_shell_def",
        arena1 = "set_arena_peds",
        arena2 = "set_arena_nopeds",

        Enable = function(shell, state, refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, shell, state, refresh)
        end
    },
    Style = {
        none = "",
        style1 = "set_mod1_style_01",
        style2 = "set_mod1_style_02",
        style3 = "set_mod1_style_03",
        style4 = "set_mod1_style_04",
        style5 = "set_mod1_style_05",
        style6 = "set_mod1_style_06",
        style7 = "set_mod1_style_07",
        style8 = "set_mod1_style_08",
        style9 = "set_mod1_style_09",

        Set = function(style, refresh)
            m.ArenaWarInterior.Style.Clear(false)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, style, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, {
                m.ArenaWarInterior.Style.style1,
                m.ArenaWarInterior.Style.style2,
                m.ArenaWarInterior.Style.style3,
                m.ArenaWarInterior.Style.style4,
                m.ArenaWarInterior.Style.style5,
                m.ArenaWarInterior.Style.style6,
                m.ArenaWarInterior.Style.style7,
                m.ArenaWarInterior.Style.style8,
                m.ArenaWarInterior.Style.style9
            }, false, refresh)
        end
    },
    ModBooth = {
        none = "",
        default = "set_int_mod_booth_def",
        booth1 = "set_int_mod_booth_ben",
        booth2 = "set_int_mod_booth_wp",
        combo = "set_int_mod_booth_combo",

        Set = function(booth, refresh)
            m.ArenaWarInterior.ModBooth.Clear(false)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, booth, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, {
                m.ArenaWarInterior.ModBooth.default,
                m.ArenaWarInterior.ModBooth.booth1,
                m.ArenaWarInterior.ModBooth.booth2,
                m.ArenaWarInterior.ModBooth.combo
            }, false, refresh)
        end
    },
    Construction = {
        construction1 = "set_int_mod_construction_01",
        construction2 = "set_int_mod_construction_02",
        construction3 = "set_int_mod_construction_03",

        Set = function(construction, state, refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, construction, state, refresh)
        end
    },
    Office = {
        standard = "set_office_standard",
        industrial = "set_office_industrial",
        hitech = "set_office_hitech",

        Set = function(office, refresh)
            m.ArenaWarInterior.Office.Clear(false)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, office, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, {
                m.ArenaWarInterior.Office.standard,
                m.ArenaWarInterior.Office.industrial,
                m.ArenaWarInterior.Office.hitech
            }, false, refresh)
        end,

        Trophy = {
            career = "set_int_mod_trophy_career",
            score  = "set_int_mod_trophy_score",
            timeserved = "set_int_mod_trophy_time_served",
            gotone = "set_int_mod_trophy_got_one",
            outtahere = "set_int_mod_trophy_outta_here",
            shunt = "set_int_mod_trophy_shunt",
            bobby = "set_int_mod_trophy_bobby",
            killed = "set_int_mod_trophy_killed",
            crowd = "set_int_mod_trophy_crowd",
            duck = "set_int_mod_trophy_duck",
            bandito = "set_int_mod_trophy_bandito",
            spinner = "set_int_mod_trophy_spinner",
            lens = "set_int_mod_trophy_lens",
            war = "set_int_mod_trophy_war",
            unstoppable = "set_int_mod_trophy_unstoppable",
            contact = "set_int_mod_trophy_contact",
            tower = "set_int_mod_trophy_tower",
            step = "set_int_mod_trophy_step",
            pegasus = "set_int_mod_trophy_pegasus",
            wageworker = "set_int_mod_trophy_wageworker",

            Enable = function(trophy, state, refresh)
                m.SetIplPropState(m.ArenaWarInterior.interiorId, trophy, state, refresh)
            end
        },

        BedroomBlocker = {
            bedroomblocker = "set_int_mod_bedroom_blocker",

            Enable = function(state, refresh)
                m.SetIplPropState(m.ArenaWarInterior.interiorId, m.ArenaWarInterior.Office.BedroomBlocker.bedroomblocker, state, refresh)
            end
        },

        Trinket = {
            trinket1 = "set_office_trinket_01",
            trinket2 = "set_office_trinket_02",
            trinket3 = "set_office_trinket_03",
            trinket4 = "set_office_trinket_04",
            trinket5 = "set_office_trinket_05",
            trinket6 = "set_office_trinket_06",
            trinket7 = "set_office_trinket_07",

            Enable = function(trinket, state, refresh)
                m.SetIplPropState(m.ArenaWarInterior.interiorId, trinket, state, refresh)
            end
        }
    },
    WorkBench = {
        clutter = "set_bench_clutter",
        bandito = "set_bandito_rc",

        Set = function(workbench, refresh)
            m.ArenaWarInterior.WorkBench.Clear(false)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, workbench, true, refresh)
        end,

        Clear = function(refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, {
                m.ArenaWarInterior.WorkBench.clutter,
                m.ArenaWarInterior.WorkBench.bandito
            }, false, refresh)
        end
    },
    Christmas = {
        tree = "set_xmas_decorations",

        Enable = function(state, refresh)
            m.SetIplPropState(m.ArenaWarInterior.interiorId, m.ArenaWarInterior.Christmas.tree, state, refresh)
        end
    },
    LoadDefault = function()
        m.ArenaWarInterior.Ipl.Load()
        m.ArenaWarInterior.Shell.Enable(m.ArenaWarInterior.Shell.shell, true, false)
        m.ArenaWarInterior.Shell.Enable(m.ArenaWarInterior.Shell.arena1, true, false)
        m.ArenaWarInterior.Style.Set(m.ArenaWarInterior.Style.style1, false)
        m.ArenaWarInterior.ModBooth.Set(m.ArenaWarInterior.ModBooth.default, false)
        m.ArenaWarInterior.Construction.Set(m.ArenaWarInterior.Construction.construction1, true, false)
        m.ArenaWarInterior.Construction.Set(m.ArenaWarInterior.Construction.construction2, true, false)
        m.ArenaWarInterior.Construction.Set(m.ArenaWarInterior.Construction.construction3, true, false)
        m.ArenaWarInterior.Office.Set(m.ArenaWarInterior.Office.standard, false)
        m.ArenaWarInterior.Office.BedroomBlocker.Enable(true, false)
        m.ArenaWarInterior.WorkBench.Set(m.ArenaWarInterior.WorkBench.clutter, false)

        RefreshInterior(m.ArenaWarInterior.interiorId)
    end
}