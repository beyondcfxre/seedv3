--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Franklin = {
    interiorId = 206849,
    Style = {
        empty = "", unpacking = "franklin_unpacking", settled = {"franklin_unpacking", "franklin_settled"}, cardboxes = "showhome_only",
        Set = function(style, refresh)
            m.Franklin.Style.Clear(false)
            if style ~= "" then
                m.SetIplPropState(m.Franklin.interiorId, style, true, refresh)
            else
                if refresh then RefreshInterior(m.Franklin.interiorId) end
            end
        end,
        Clear = function(refresh) m.SetIplPropState(m.Franklin.interiorId, {m.Franklin.Style.settled, m.Franklin.Style.unpacking, m.Franklin.Style.cardboxes}, false, refresh) end
    },
    GlassDoor = {
        opened = "unlocked", closed = "locked",
        Set = function(door, refresh)
            m.Franklin.GlassDoor.Clear(false)
            m.SetIplPropState(m.Franklin.interiorId, door, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Franklin.interiorId, {m.Franklin.GlassDoor.opened, m.Franklin.GlassDoor.closed}, false, refresh) end
    },
    Details = {
        flyer = "progress_flyer",
        tux = "progress_tux",
        tshirt = "progress_tshirt",
        bong = "bong_and_wine",
        Enable = function(details, state, refresh) m.SetIplPropState(m.Franklin.interiorId, details, state, refresh) end
    },

    LoadDefault = function()
        m.Franklin.Style.Set(m.Franklin.Style.empty)
        m.Franklin.GlassDoor.Set(m.Franklin.GlassDoor.opened)
        m.Franklin.Details.Enable(m.Franklin.Details.flyer, false)
        m.Franklin.Details.Enable(m.Franklin.Details.tux, false)
        m.Franklin.Details.Enable(m.Franklin.Details.tshirt, false)
        m.Franklin.Details.Enable(m.Franklin.Details.bong, false)
        RefreshInterior(m.Franklin.interiorId)
    end
}
