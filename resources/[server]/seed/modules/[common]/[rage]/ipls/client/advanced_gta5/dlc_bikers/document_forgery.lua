--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerDocumentForgery = {
    interiorId = 246785,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_6_biker_dlc_int_ware05_milo",
            Load = function() m.EnableIpl(m.BikerDocumentForgery.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerDocumentForgery.Ipl.Interior.ipl, false) end
        },
    },
    Style = {
        basic = "interior_basic", upgrade = "interior_upgrade",
        Set = function(style, refresh)
            m.BikerDocumentForgery.Style.Clear(false)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, {m.BikerDocumentForgery.Style.basic, m.BikerDocumentForgery.Style.upgrade}, false, refresh)
        end
    },
    Equipment = {
        none = "", basic = "equipment_basic", upgrade = "equipment_upgrade",
        Set = function(eqpt, refresh)
            m.BikerDocumentForgery.Equipment.Clear(false)
            if eqpt ~= "" then
                m.SetIplPropState(m.BikerDocumentForgery.interiorId, eqpt, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerDocumentForgery.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, {m.BikerDocumentForgery.Equipment.basic, m.BikerDocumentForgery.Equipment.upgrade}, false, refresh)
        end
    },
    Security = {
        basic = "security_low", upgrade = "security_high",
        Set = function(security, refresh)
            m.BikerDocumentForgery.Security.Clear(false)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, security, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, {m.BikerDocumentForgery.Security.basic, m.BikerDocumentForgery.Security.upgrade}, false, refresh)
        end
    },
    Details = {
        Chairs = {
            A = "chair01", B = "chair02", C = "chair03", D = "chair04",
            E = "chair05", F = "chair06", G = "chair07",
        },
        production = "production",
        furnitures = "set_up",
        clutter = "clutter",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.BikerDocumentForgery.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.BikerDocumentForgery.Ipl.Interior.Load()
        m.BikerDocumentForgery.Style.Set(m.BikerDocumentForgery.Style.basic)
        m.BikerDocumentForgery.Security.Set(m.BikerDocumentForgery.Security.basic)
        m.BikerDocumentForgery.Equipment.Set(m.BikerDocumentForgery.Equipment.basic)
        m.BikerDocumentForgery.Details.Enable(m.BikerDocumentForgery.Details.production, false)
        m.BikerDocumentForgery.Details.Enable(m.BikerDocumentForgery.Details.furnitures, false)
        m.BikerDocumentForgery.Details.Enable(m.BikerDocumentForgery.Details.clutter, false)
        m.BikerDocumentForgery.Details.Enable(m.BikerDocumentForgery.Details.Chairs, true)
        RefreshInterior(m.BikerDocumentForgery.interiorId)
    end
}
