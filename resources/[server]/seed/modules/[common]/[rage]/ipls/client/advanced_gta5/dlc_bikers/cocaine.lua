--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerCocaine = {
    interiorId = 247553,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_4_biker_dlc_int_ware03_milo",
            Load = function() m.EnableIpl(m.BikerCocaine.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerCocaine.Ipl.Interior.ipl, false) end
        },
    },
    Style = {
        none = "",
        basic = {"set_up", "equipment_basic", "coke_press_basic", "production_basic", "table_equipment"},
        upgrade = {"set_up", "equipment_upgrade", "coke_press_upgrade", "production_upgrade", "table_equipment_upgrade"},
        Set = function(style, refresh)
            m.BikerCocaine.Style.Clear(false)
            if style ~= "" then
                m.SetIplPropState(m.BikerCocaine.interiorId, style, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCocaine.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCocaine.interiorId, {m.BikerCocaine.Style.basic, m.BikerCocaine.Style.upgrade}, false, refresh)
        end
    },
    Security = {
        none = "", basic = "security_low", upgrade = "security_high",
        Set = function(security, refresh)
            m.BikerCocaine.Security.Clear(false)
            if security ~= "" then
                m.SetIplPropState(m.BikerCocaine.interiorId, security, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerCocaine.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerCocaine.interiorId, {m.BikerCocaine.Security.basic, m.BikerCocaine.Security.upgrade}, false, refresh)
        end
    },
    Details = {
        cokeBasic1 = "coke_cut_01",
        cokeBasic2 = "coke_cut_02",
        cokeBasic3 = "coke_cut_03",
        cokeUpgrade1 = "coke_cut_04",
        cokeUpgrade2 = "coke_cut_05",
        Enable = function(details, state, refresh)
            m.SetIplPropState(m.BikerCocaine.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.BikerCocaine.Ipl.Interior.Load()
        m.BikerCocaine.Style.Set(m.BikerCocaine.Style.basic)
        m.BikerCocaine.Security.Set(m.BikerCocaine.Security.none)
        RefreshInterior(m.BikerCocaine.interiorId)
    end
}
