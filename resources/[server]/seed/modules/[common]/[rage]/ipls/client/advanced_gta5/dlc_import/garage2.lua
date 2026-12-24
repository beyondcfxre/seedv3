--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ImportCEOGarage2 = {
    Part = {
        Garage1 = {interiorId = 254465, ipl = "imp_dt1_11_cargarage_a"},
        Garage2 = {interiorId = 254721, ipl = "imp_dt1_11_cargarage_b"},
        Garage3 = {interiorId = 254977, ipl = "imp_dt1_11_cargarage_c"},
        ModShop = {interiorId = 255233, ipl = "imp_dt1_11_modgarage"},

        Load = function(part) m.EnableIpl(part.ipl, true) end,
        Remove = function(part) m.EnableIpl(part.ipl, false) end,
        Clear = function() m.EnableIpl({m.ImportCEOGarage2.Part.Garage1.ipl, m.ImportCEOGarage2.Part.Garage2.ipl, m.ImportCEOGarage2.Part.Garage3.ipl}, false) end,
    },
    Style = {
        concrete = "garage_decor_01", plain = "garage_decor_02", marble = "garage_decor_03", wooden = "garage_decor_04",
        Set = function(part, style, refresh)
            m.ImportCEOGarage2.Style.Clear(part)
            m.SetIplPropState(part.interiorId, style, true, refresh)
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {m.ImportCEOGarage2.Style.concrete, m.ImportCEOGarage2.Style.plain, m.ImportCEOGarage2.Style.marble, m.ImportCEOGarage2.Style.wooden}, false, true)
        end
    },
    Numbering = {
        none = "",
        Level1 = {
            style1 = "numbering_style01_n1", style2 = "numbering_style02_n1", style3 = "numbering_style03_n1",
            style4 = "numbering_style04_n1", style5 = "numbering_style05_n1", style6 = "numbering_style06_n1",
            style7 = "numbering_style07_n1", style8 = "numbering_style08_n1", style9 = "numbering_style09_n1",
        },
        Level2 = {
            style1 = "numbering_style01_n2", style2 = "numbering_style02_n2", style3 = "numbering_style03_n2",
            style4 = "numbering_style04_n2", style5 = "numbering_style05_n2", style6 = "numbering_style06_n2",
            style7 = "numbering_style07_n2", style8 = "numbering_style08_n2", style9 = "numbering_style09_n2",
        },
        Level3 = {
            style1 = "numbering_style01_n3", style2 = "numbering_style02_n3", style3 = "numbering_style03_n3",
            style4 = "numbering_style04_n3", style5 = "numbering_style05_n3", style6 = "numbering_style06_n3",
            style7 = "numbering_style07_n3", style8 = "numbering_style08_n3", style9 = "numbering_style09_n3",
        },
        Set = function(part, num, refresh)
            m.ImportCEOGarage2.Numbering.Clear(part)
            if num ~= nil then
                m.SetIplPropState(part.interiorId, num, true, refresh)
            else
                if refresh then RefreshInterior(part.interiorId) end
            end
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {m.ImportCEOGarage2.Numbering.Level1, m.ImportCEOGarage2.Numbering.Level2, m.ImportCEOGarage2.Numbering.Level3}, false, true)
        end
    },
    Lighting = {
        none = "",
        style1 = "lighting_option01", style2 = "lighting_option02", style3 = "lighting_option03",
        style4 = "lighting_option04", style5 = "lighting_option05", style6 = "lighting_option06",
        style7 = "lighting_option07", style8 = "lighting_option08", style9 = "lighting_option09",

        Set = function(part, light, refresh)
            m.ImportCEOGarage2.Lighting.Clear(part)
            if light ~= nil then
                m.SetIplPropState(part.interiorId, light, true, refresh)
            else
                if refresh then RefreshInterior(part.interiorId) end
            end
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {
                m.ImportCEOGarage2.Lighting.style1, m.ImportCEOGarage2.Lighting.style2, m.ImportCEOGarage2.Lighting.style3,
                m.ImportCEOGarage2.Lighting.style4, m.ImportCEOGarage2.Lighting.style5, m.ImportCEOGarage2.Lighting.style6,
                m.ImportCEOGarage2.Lighting.style7, m.ImportCEOGarage2.Lighting.style8, m.ImportCEOGarage2.Lighting.style9
            }, false, true)
        end
    },
    ModShop = {
        Floor = {
            default = "",
            city = "floor_vinyl_01", seabed = "floor_vinyl_02", aliens = "floor_vinyl_03",
            clouds = "floor_vinyl_04", money = "floor_vinyl_05", zebra = "floor_vinyl_06",
            blackWhite = "floor_vinyl_07", barcode = "floor_vinyl_08", paintbrushBW = "floor_vinyl_09",
            grid = "floor_vinyl_10", splashes = "floor_vinyl_11", squares = "floor_vinyl_12",
            mosaic = "floor_vinyl_13", paintbrushColor = "floor_vinyl_14", curvesColor = "floor_vinyl_15",
            marbleBrown = "floor_vinyl_16", marbleBlue = "floor_vinyl_17", marbleBW = "floor_vinyl_18",
            maze = "floor_vinyl_19",

            Set = function(floor, refresh)
                m.ImportCEOGarage2.ModShop.Floor.Clear()
                if floor ~= nil then
                    m.SetIplPropState(m.ImportCEOGarage2.Part.ModShop.interiorId, floor, true, refresh)
                else
                    if refresh then RefreshInterior(m.ImportCEOGarage2.Part.ModShop.interiorId) end
                end
            end,
            Clear = function()
                m.SetIplPropState(m.ImportCEOGarage2.Part.ModShop.interiorId, {
                    m.ImportCEOGarage2.ModShop.Floor.city, m.ImportCEOGarage2.ModShop.Floor.seabed, m.ImportCEOGarage2.ModShop.Floor.aliens,
                    m.ImportCEOGarage2.ModShop.Floor.clouds, m.ImportCEOGarage2.ModShop.Floor.money, m.ImportCEOGarage2.ModShop.Floor.zebra,
                    m.ImportCEOGarage2.ModShop.Floor.blackWhite, m.ImportCEOGarage2.ModShop.Floor.barcode, m.ImportCEOGarage2.ModShop.Floor.paintbrushBW,
                    m.ImportCEOGarage2.ModShop.Floor.grid, m.ImportCEOGarage2.ModShop.Floor.splashes, m.ImportCEOGarage2.ModShop.Floor.squares,
                    m.ImportCEOGarage2.ModShop.Floor.mosaic, m.ImportCEOGarage2.ModShop.Floor.paintbrushColor, m.ImportCEOGarage2.ModShop.Floor.curvesColor,
                    m.ImportCEOGarage2.ModShop.Floor.marbleBrown, m.ImportCEOGarage2.ModShop.Floor.marbleBlue, m.ImportCEOGarage2.ModShop.Floor.marbleBW,
                    m.ImportCEOGarage2.ModShop.Floor.maze
                }, false, true)
            end
        }
    },

    LoadDefault = function()
        m.ImportCEOGarage2.Part.Load(m.ImportCEOGarage2.Part.Garage1)
        m.ImportCEOGarage2.Style.Set(m.ImportCEOGarage2.Part.Garage1, m.ImportCEOGarage2.Style.concrete, false)
        m.ImportCEOGarage2.Numbering.Set(m.ImportCEOGarage2.Part.Garage1, m.ImportCEOGarage2.Numbering.Level1.style1, false)
        m.ImportCEOGarage2.Lighting.Set(m.ImportCEOGarage2.Part.Garage1, m.ImportCEOGarage2.Lighting.style1, true)
        
        m.ImportCEOGarage2.Part.Load(m.ImportCEOGarage2.Part.ModShop)
        m.ImportCEOGarage2.ModShop.Floor.Set(m.ImportCEOGarage2.ModShop.Floor.default, true)
    end
}
