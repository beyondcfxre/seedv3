--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.AgentsOffice = {
    interiorId = 297985,

    Style = {
        bed = "set_bed",
        mess = "collision_z9mhn5",

        Set = function(style, refresh)
            m.AgentsOffice.Style.Clear(refresh)

            m.SetIplPropState(m.AgentsOffice.interiorId, style, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.AgentsOffice.interiorId, {
                m.AgentsOffice.Style.bed,
                m.AgentsOffice.Style.mess
            }, false, refresh)
        end
    },

    Details = {
        laptop = "set_laptop",
        ammo = "set_ammo",
        intel = "set_intel",
        weapons = "set_weapons",
        tools = "collision_9k04j35",
        booze = "set_24_2",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.AgentsOffice.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.AgentsOffice.Style.Set(m.AgentsOffice.Style.bed, false)

        m.AgentsOffice.Details.Enable(m.AgentsOffice.Details.laptop, true, false)
        m.AgentsOffice.Details.Enable(m.AgentsOffice.Details.booze, true, false)

        RefreshInterior(m.AgentsOffice.interiorId)
    end
}
