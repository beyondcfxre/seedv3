--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Ammunations = {
    ammunationsId = {
        140289,
        153857,
        168193,
        164609,
        176385,
        175617,
        200961,
        180481,
        178689
    },
    gunclubsId = {
        137729,
        248065
    },
    Details = {
        hooks = "GunStoreHooks",
        hooksClub = "GunClubWallHooks",
        Enable = function(details, state, refresh)
            if details == m.Ammunations.Details.hooks then
                m.SetIplPropState(m.Ammunations.ammunationsId, details, state, refresh)
            elseif details == m.Ammunations.Details.hooksClub then
                m.SetIplPropState(m.Ammunations.gunclubsId, details, state, refresh)
            end

        end
    },

    LoadDefault = function()
        m.Ammunations.Details.Enable(m.Ammunations.Details.hooks, true, true)
        m.Ammunations.Details.Enable(m.Ammunations.Details.hooksClub, true, true)
    end
}
