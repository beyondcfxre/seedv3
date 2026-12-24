--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MercenariesLab = {
    interiorId = 292097,

    Details = {
        levers = "entity_set_levers",
        crates = "entity_set_crates",
        weapons = "entity_set_weapons",
        lights = "entity_set_lift_lights",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.MercenariesLab.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.MercenariesLab.Details.Enable(m.MercenariesLab.Details.levers, true, false)
        m.MercenariesLab.Details.Enable(m.MercenariesLab.Details.crates, true, false)
        m.MercenariesLab.Details.Enable(m.MercenariesLab.Details.weapons, true, false)
        m.MercenariesLab.Details.Enable(m.MercenariesLab.Details.lights, true, false)

        RefreshInterior(m.MercenariesLab.interiorId)
    end
}