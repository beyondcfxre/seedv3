--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.TrevorsTrailer = {
    interiorId = 2562,
    Interior = {
        tidy = "trevorstrailertidy", trash = "TrevorsTrailerTrash",
        Set = function(interior)
            m.TrevorsTrailer.Interior.Clear()
            m.EnableIpl(interior, true)
        end,
        Clear = function() m.EnableIpl({m.TrevorsTrailer.Interior.tidy, m.TrevorsTrailer.Interior.trash}, false) end
    },
    Details = {
        copHelmet = "V_26_Trevor_Helmet3",
        briefcase = "V_24_Trevor_Briefcase3",
        michaelStuff = "V_26_Michael_Stay3",
        Enable = function(details, state, refresh) m.SetIplPropState(m.TrevorsTrailer.interiorId, details, state, refresh) end
    },

    LoadDefault = function()
        m.TrevorsTrailer.Interior.Set(m.TrevorsTrailer.Interior.trash)
        m.TrevorsTrailer.Details.Enable(m.TrevorsTrailer.Details.copHelmet, false, false)
        m.TrevorsTrailer.Details.Enable(m.TrevorsTrailer.Details.briefcase, false, false)
        m.TrevorsTrailer.Details.Enable(m.TrevorsTrailer.Details.michaelStuff, false, false)
        RefreshInterior(m.TrevorsTrailer.interiorId)
    end
}
