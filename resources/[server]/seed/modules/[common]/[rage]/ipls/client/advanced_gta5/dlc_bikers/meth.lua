--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerMethLab = {
    interiorId = 247041,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_2_biker_dlc_int_ware01_milo",
            Load = function() m.EnableIpl(m.BikerMethLab.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerMethLab.Ipl.Interior.ipl, false) end
        },
    },
    Style = {
        none = "", empty = "meth_lab_empty", basic = {"meth_lab_basic", "meth_lab_setup"}, upgrade = {"meth_lab_upgrade", "meth_lab_setup"},
        Set = function(style, refresh)
            m.BikerMethLab.Style.Clear(false)
            if style ~= "" then
                m.SetIplPropState(m.BikerMethLab.interiorId, style, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerMethLab.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerMethLab.interiorId, {m.BikerMethLab.Style.empty, m.BikerMethLab.Style.basic, m.BikerMethLab.Style.upgrade}, false, refresh)
        end
    },
    Security = {
        none = "", upgrade = "meth_lab_security_high",
        Set = function(security, refresh)
            m.BikerMethLab.Security.Clear(false)
            if security ~= "" then
                m.SetIplPropState(m.BikerMethLab.interiorId, security, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerMethLab.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerMethLab.interiorId, m.BikerMethLab.Security.upgrade, false, refresh)
        end
    },
    Details = {
        production = "meth_lab_production",
        Enable = function(details, state, refresh)
            m.SetIplPropState(m.BikerMethLab.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.BikerMethLab.Ipl.Interior.Load()
        m.BikerMethLab.Style.Set(m.BikerMethLab.Style.empty)
        m.BikerMethLab.Security.Set(m.BikerMethLab.Security.none)
        m.BikerMethLab.Details.Enable(m.BikerMethLab.Details.production, false)
        RefreshInterior(m.BikerMethLab.interiorId)
    end
}
