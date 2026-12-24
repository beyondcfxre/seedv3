--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MercenariesClub = {
    interiorId = 291841,

    Style = {
        empty = "entity_set_no_plus",
        club = {
            "entity_set_plus",
            "entity_set_backdrop_frames",
            "entity_set_signs"
        },

        Set = function(style, refresh)
            m.MercenariesClub.Style.Clear(false)

            m.SetIplPropState(m.MercenariesClub.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.MercenariesClub.interiorId, {
                m.MercenariesClub.Style.empty,
                m.MercenariesClub.Style.club
            }, false, refresh)
        end
    },

    Stairs = {
        stairs = "entity_set_stairs",

        Enable = function(state, refresh)
            m.SetIplPropState(m.MercenariesClub.interiorId, m.MercenariesClub.Stairs.stairs, state, refresh)
        end
    },

    LoadDefault = function()
        m.MercenariesClub.Style.Set(m.MercenariesClub.Style.empty, false)
        m.MercenariesClub.Stairs.Enable(true, false)

        RefreshInterior(m.MercenariesClub.interiorId)
    end
}