--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.LesterFactory = {
    interiorId = 92674,
    Details = {
        bluePrint = "V_53_Agency_Blueprint",
        bag = "V_35_KitBag",
        fireMan = "V_35_Fireman",
        armour = "V_35_Body_Armour",
        gasMask = "Jewel_Gasmasks",
        janitorStuff = "v_53_agency _overalls",
        Enable = function(details, state, refresh) m.SetIplPropState(m.LesterFactory.interiorId, details, state, refresh) end
    },

    LoadDefault = function()
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.bluePrint, false)
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.bag, false)
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.fireMan, false)
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.armour, false)
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.gasMask, false)
        m.LesterFactory.Details.Enable(m.LesterFactory.Details.janitorStuff, false)
        RefreshInterior(m.LesterFactory.interiorId)
    end
}
