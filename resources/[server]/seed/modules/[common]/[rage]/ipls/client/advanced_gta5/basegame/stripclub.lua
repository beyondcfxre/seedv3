--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.StripClub = {
    interiorId = 197121,
    Mess = {
        mess = "V_19_Trevor_Mess",
        Enable = function(state) m.SetIplPropState(m.StripClub.interiorId, m.StripClub.Mess.mess, state, true) end
    },

    LoadDefault = function()
        m.StripClub.Mess.Enable(false)
    end
}
