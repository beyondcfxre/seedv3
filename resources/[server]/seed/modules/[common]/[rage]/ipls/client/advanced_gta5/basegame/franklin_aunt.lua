--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.FranklinAunt = {
    interiorId = 197889,
    Style = {
        empty = "", franklinStuff = "V_57_FranklinStuff", franklinLeft = "V_57_Franklin_LEFT",
        Set = function(style, refresh)
            m.FranklinAunt.Style.Clear(false)
            if style ~= "" then
                m.SetIplPropState(m.FranklinAunt.interiorId, style, true, refresh)
            else
                if refresh then RefreshInterior(m.FranklinAunt.interiorId) end
            end
        end,
        Clear = function(refresh) m.SetIplPropState(m.FranklinAunt.interiorId, {m.FranklinAunt.Style.franklinStuff, m.FranklinAunt.Style.franklinLeft}, false, refresh) end
    },
    Details = {
        bandana = "V_57_GangBandana",
        bag = "V_57_Safari",
        Enable = function(details, state, refresh) m.SetIplPropState(m.FranklinAunt.interiorId, details, state, refresh) end
    },

    LoadDefault = function()
        m.FranklinAunt.Style.Set(m.FranklinAunt.Style.empty)
        m.FranklinAunt.Details.Enable(m.FranklinAunt.Details.bandana, false)
        m.FranklinAunt.Details.Enable(m.FranklinAunt.Details.bag, false)
        RefreshInterior(m.FranklinAunt.interiorId)
    end
}
