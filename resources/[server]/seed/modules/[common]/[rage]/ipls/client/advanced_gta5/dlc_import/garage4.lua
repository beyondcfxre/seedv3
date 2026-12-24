--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ImportCEOGarage4 = {
    Part = {
        Garage1 = {interiorId = 256513, ipl = "imp_sm_15_cargarage_a"},
        Garage2 = {interiorId = 256769, ipl = "imp_sm_15_cargarage_b"},
        Garage3 = {interiorId = 257025, ipl = "imp_sm_15_cargarage_c"},
        ModShop = {interiorId = 257281, ipl = "imp_sm_15_modgarage"},

        Load = function(part) m.EnableIpl(part.ipl, true) end,
        Remove = function(part) m.EnableIpl(part.ipl, false) end,
        Clear = function() m.EnableIpl({m.ImportCEOGarage4.Part.Garage1.ipl, m.ImportCEOGarage4.Part.Garage2.ipl, m.ImportCEOGarage4.Part.Garage3.ipl}, false) end,
    },
    Style = {
        concrete = "garage_decor_01", plain = "garage_decor_02", marble = "garage_decor_03", wooden = "garage_decor_04",
        Set = function(part, style, refresh)
            m.ImportCEOGarage4.Style.Clear(part)
            m.SetIplPropState(part.interiorId, style, true, refresh)
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {m.ImportCEOGarage4.Style.concrete, m.ImportCEOGarage4.Style.plain, m.ImportCEOGarage4.Style.marble, m.ImportCEOGarage4.Style.wooden}, false, true)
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
            m.ImportCEOGarage4.Numbering.Clear(part)
            if num ~= nil then
                m.SetIplPropState(part.interiorId, num, true, refresh)
            else
                if refresh then RefreshInterior(part.interiorId) end
            end
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {m.ImportCEOGarage4.Numbering.Level1, m.ImportCEOGarage4.Numbering.Level2, m.ImportCEOGarage4.Numbering.Level3}, false, true)
        end
    },
    Lighting = {
        none = "",
        style1 = "lighting_option01", style2 = "lighting_option02", style3 = "lighting_option03",
        style4 = "lighting_option04", style5 = "lighting_option05", style6 = "lighting_option06",
        style7 = "lighting_option07", style8 = "lighting_option08", style9 = "lighting_option09",

        Set = function(part, light, refresh)
            m.ImportCEOGarage4.Lighting.Clear(part)
            if light ~= nil then
                m.SetIplPropState(part.interiorId, light, true, refresh)
            else
                if refresh then RefreshInterior(part.interiorId) end
            end
        end,
        Clear = function(part)
            m.SetIplPropState(part.interiorId, {
                m.ImportCEOGarage4.Lighting.style1, m.ImportCEOGarage4.Lighting.style2, m.ImportCEOGarage4.Lighting.style3,
                m.ImportCEOGarage4.Lighting.style4, m.ImportCEOGarage4.Lighting.style5, m.ImportCEOGarage4.Lighting.style6,
                m.ImportCEOGarage4.Lighting.style7, m.ImportCEOGarage4.Lighting.style8, m.ImportCEOGarage4.Lighting.style9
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
                m.ImportCEOGarage4.ModShop.Floor.Clear()
                if floor ~= nil then
                    m.SetIplPropState(m.ImportCEOGarage4.Part.ModShop.interiorId, floor, true, refresh)
                else
                    if refresh then RefreshInterior(m.ImportCEOGarage4.Part.ModShop.interiorId) end
                end
            end,
            Clear = function()
                m.SetIplPropState(m.ImportCEOGarage4.Part.ModShop.interiorId, {
                    m.ImportCEOGarage4.ModShop.Floor.city, m.ImportCEOGarage4.ModShop.Floor.seabed, m.ImportCEOGarage4.ModShop.Floor.aliens,
                    m.ImportCEOGarage4.ModShop.Floor.clouds, m.ImportCEOGarage4.ModShop.Floor.money, m.ImportCEOGarage4.ModShop.Floor.zebra,
                    m.ImportCEOGarage4.ModShop.Floor.blackWhite, m.ImportCEOGarage4.ModShop.Floor.barcode, m.ImportCEOGarage4.ModShop.Floor.paintbrushBW,
                    m.ImportCEOGarage4.ModShop.Floor.grid, m.ImportCEOGarage4.ModShop.Floor.splashes, m.ImportCEOGarage4.ModShop.Floor.squares,
                    m.ImportCEOGarage4.ModShop.Floor.mosaic, m.ImportCEOGarage4.ModShop.Floor.paintbrushColor, m.ImportCEOGarage4.ModShop.Floor.curvesColor,
                    m.ImportCEOGarage4.ModShop.Floor.marbleBrown, m.ImportCEOGarage4.ModShop.Floor.marbleBlue, m.ImportCEOGarage4.ModShop.Floor.marbleBW,
                    m.ImportCEOGarage4.ModShop.Floor.maze
                }, false, true)
            end
        }
    },

    LoadDefault = function()
        m.ImportCEOGarage4.Part.Load(m.ImportCEOGarage4.Part.Garage2)

        m.ImportCEOGarage4.Style.Set(m.ImportCEOGarage4.Part.Garage2, m.ImportCEOGarage4.Style.concrete, false)
        m.ImportCEOGarage4.Numbering.Set(m.ImportCEOGarage4.Part.Garage2, m.ImportCEOGarage4.Numbering.Level1.style1, false)
        m.ImportCEOGarage4.Lighting.Set(m.ImportCEOGarage4.Part.Garage2, m.ImportCEOGarage4.Lighting.style1, true)
        
        m.ImportCEOGarage4.Part.Load(m.ImportCEOGarage4.Part.ModShop)
        m.ImportCEOGarage4.ModShop.Floor.Set(m.ImportCEOGarage4.ModShop.Floor.default, true)
    end
}
