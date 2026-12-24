--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.SmugglerHangar = {
    interiorId = 260353,
    Ipl = {
        Interior = {
            ipl = "sm_smugdlc_interior_placement_interior_0_smugdlc_int_01_milo_",
            Load = function() m.EnableIpl(m.SmugglerHangar.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.SmugglerHangar.Ipl.Interior.ipl, false) end
        },
    },
    Colors = {
        colorSet1 = 1,
        colorSet2 = 2,
        colorSet3 = 3,
        colorSet4 = 4,
        colorSet5 = 5,
        colorSet6 = 6,
        colorSet7 = 7,
        colorSet8 = 8,
        colorSet9 = 9
    },
    Walls = {
        default = "set_tint_shell",
        SetColor = function(color, refresh)
            m.SetIplPropState(m.SmugglerHangar.interiorId, m.SmugglerHangar.Walls.default, true, refresh)
            SetInteriorPropColor(m.SmugglerHangar.interiorId, m.SmugglerHangar.Walls.default, color)
        end,
    },
    Floor = {
        Style = {
            none = "", raw = "set_floor_1", plain = "set_floor_2",
            Set = function(floor, refresh)
                m.SmugglerHangar.Floor.Style.Clear(false)
                m.SetIplPropState(m.SmugglerHangar.interiorId, floor, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Floor.Style.raw, m.SmugglerHangar.Floor.Style.plain}, false, refresh)
            end
        },
        Decals = {
            none = "",
            decal1 = "set_floor_decal_1", decal2 = "set_floor_decal_2", decal4 = "set_floor_decal_3", decal3 = "set_floor_decal_4",
            decal5 = "set_floor_decal_5", decal6 = "set_floor_decal_6", decal7 = "set_floor_decal_7", decal8 = "set_floor_decal_8",
            decal9 = "set_floor_decal_9",
            Set = function(decal, color, refresh)
                if color == nil then color = 1 end
                m.SmugglerHangar.Floor.Decals.Clear(false)
                m.SetIplPropState(m.SmugglerHangar.interiorId, decal, true, refresh)
                SetInteriorPropColor(m.SmugglerHangar.interiorId, decal, color)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Floor.Decals.decal1, m.SmugglerHangar.Floor.Decals.decal2, m.SmugglerHangar.Floor.Decals.decal3,
                m.SmugglerHangar.Floor.Decals.decal4, m.SmugglerHangar.Floor.Decals.decal5, m.SmugglerHangar.Floor.Decals.decal6, m.SmugglerHangar.Floor.Decals.decal7,
                m.SmugglerHangar.Floor.Decals.decal8, m.SmugglerHangar.Floor.Decals.decal9}, false, refresh)
            end
        }
    },
    Cranes = {
        on = "set_crane_tint", off = "",
        Set = function(crane, color, refresh)
            m.SmugglerHangar.Cranes.Clear()
            if crane ~= "" then
                m.SetIplPropState(m.SmugglerHangar.interiorId, crane, true, refresh)
                SetInteriorPropColor(m.SmugglerHangar.interiorId, crane, color)
            else
                if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SmugglerHangar.interiorId, m.SmugglerHangar.Cranes.on, false, refresh)
        end
    },
    ModArea = {
        on = "set_modarea", off = "",
        Set = function(mod, color, refresh)
            if color == nil then color = 1 end
            m.SmugglerHangar.ModArea.Clear(false)
            if mod ~= "" then 
                m.SetIplPropState(m.SmugglerHangar.interiorId, mod, true, refresh)
                SetInteriorPropColor(m.SmugglerHangar.interiorId, mod, color)
            else
                if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SmugglerHangar.interiorId, m.SmugglerHangar.ModArea.on, false, refresh)
        end	
    },
    Office = {
        basic = "set_office_basic", modern = "set_office_modern", traditional = "set_office_traditional",
        Set = function(office, refresh)
            m.SmugglerHangar.Office.Clear(false)
            m.SetIplPropState(m.SmugglerHangar.interiorId, office, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Office.basic, m.SmugglerHangar.Office.modern, m.SmugglerHangar.Office.traditional}, false, refresh)
        end	
    },
    Bedroom = {
        Style = {
            none = "", modern = {"set_bedroom_modern", "set_bedroom_tint"}, traditional = {"set_bedroom_traditional", "set_bedroom_tint"},
            Set = function(bed, color, refresh)
                if color == nil then color = 1 end
                m.SmugglerHangar.Bedroom.Style.Clear(false)
                if bed ~= "" then
                    m.SetIplPropState(m.SmugglerHangar.interiorId, bed, true, refresh)
                    SetInteriorPropColor(m.SmugglerHangar.interiorId, "set_bedroom_tint", color)
                else
                    if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
                end
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Bedroom.Style.modern, m.SmugglerHangar.Bedroom.Style.traditional}, false, refresh)
            end	
        },
        Blinds = {
            none = "", opened = "set_bedroom_blinds_open", closed = "set_bedroom_blinds_closed",
            Set = function(blinds, refresh)
                m.SmugglerHangar.Bedroom.Blinds.Clear(false)
                if blinds ~= "" then
                    m.SetIplPropState(m.SmugglerHangar.interiorId, blinds, true, refresh)
                else
                    if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
                end
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Bedroom.Blinds.opened, m.SmugglerHangar.Bedroom.Blinds.closed}, false, refresh)
            end	
        }
    },
    Lighting = {
        FakeLights = {
            none = "", yellow = 2, blue = 1, white = 0,
            Set = function(light, refresh)
                m.SmugglerHangar.Lighting.FakeLights.Clear(false)
                if light ~= "" then
                    m.SetIplPropState(m.SmugglerHangar.interiorId, "set_lighting_tint_props", true, refresh)
                    SetInteriorPropColor(m.SmugglerHangar.interiorId, "set_lighting_tint_props", light)
                else
                    if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
                end
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, "set_lighting_tint_props", false, refresh)
            end	
        },
        Ceiling = {
            none = "", yellow = "set_lighting_hangar_a", blue = "set_lighting_hangar_b", white = "set_lighting_hangar_c",
            Set = function(light, refresh)
                m.SmugglerHangar.Lighting.Ceiling.Clear(false)
                if light ~= "" then
                    m.SetIplPropState(m.SmugglerHangar.interiorId, light, true, refresh)
                else
                    if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
                end
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Lighting.Ceiling.yellow, m.SmugglerHangar.Lighting.Ceiling.blue, m.SmugglerHangar.Lighting.Ceiling.white}, false, refresh)
            end	
        },
        Walls = {
            none = "", neutral = "set_lighting_wall_neutral", blue = "set_lighting_wall_tint01", orange = "set_lighting_wall_tint02",
            lightYellow = "set_lighting_wall_tint03", lightYellow2 = "set_lighting_wall_tint04", dimmed = "set_lighting_wall_tint05",
            strongYellow = "set_lighting_wall_tint06", white = "set_lighting_wall_tint07", lightGreen = "set_lighting_wall_tint08",
            yellow = "set_lighting_wall_tint09",
            Set = function(light, refresh)
                m.SmugglerHangar.Lighting.Walls.Clear(false)
                if light ~= "" then
                    m.SetIplPropState(m.SmugglerHangar.interiorId, light, true, refresh)
                else
                    if refresh then RefreshInterior(m.SmugglerHangar.interiorId) end
                end
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.SmugglerHangar.interiorId, {m.SmugglerHangar.Lighting.Walls.neutral, m.SmugglerHangar.Lighting.Walls.blue, m.SmugglerHangar.Lighting.Walls.orange,
                    m.SmugglerHangar.Lighting.Walls.lightYellow, m.SmugglerHangar.Lighting.Walls.lightYellow2, m.SmugglerHangar.Lighting.Walls.dimmed,
                    m.SmugglerHangar.Lighting.Walls.strongYellow, m.SmugglerHangar.Lighting.Walls.white, m.SmugglerHangar.Lighting.Walls.lightGreen,
                    m.SmugglerHangar.Lighting.Walls.yellow}, false, refresh)
            end	
        }
    },
    Details = {
        bedroomClutter = "set_bedroom_clutter",
        Enable = function(details, state, refresh)
            m.SetIplPropState(m.SmugglerHangar.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.SmugglerHangar.Ipl.Interior.Load()
        
        m.SmugglerHangar.Walls.SetColor(m.SmugglerHangar.Colors.colorSet1)
        m.SmugglerHangar.Cranes.Set(m.SmugglerHangar.Cranes.off, m.SmugglerHangar.Colors.colorSet1)
        m.SmugglerHangar.Floor.Style.Set(m.SmugglerHangar.Floor.Style.plain)
        m.SmugglerHangar.Floor.Decals.Set(m.SmugglerHangar.Floor.Decals.decal1, m.SmugglerHangar.Colors.colorSet1)

        m.SmugglerHangar.Lighting.Ceiling.Set(m.SmugglerHangar.Lighting.Ceiling.yellow)
        m.SmugglerHangar.Lighting.Walls.Set(m.SmugglerHangar.Lighting.Walls.neutral)
        m.SmugglerHangar.Lighting.FakeLights.Set(m.SmugglerHangar.Lighting.FakeLights.yellow)

        m.SmugglerHangar.ModArea.Set(m.SmugglerHangar.ModArea.off, m.SmugglerHangar.Colors.colorSet1)

        m.SmugglerHangar.Office.Set(m.SmugglerHangar.Office.basic)

        m.SmugglerHangar.Bedroom.Style.Set(m.SmugglerHangar.Bedroom.Style.none, m.SmugglerHangar.Colors.colorSet1)
        m.SmugglerHangar.Bedroom.Blinds.Set(m.SmugglerHangar.Bedroom.Blinds.none)

        RefreshInterior(m.SmugglerHangar.interiorId)
    end
}
