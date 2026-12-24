--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MercenariesFixes = {
    ipl = "m23_1_legacy_fixes",

    Enable = function(state)
        m.EnableIpl(m.MercenariesFixes.ipl, state)
    end,

    LoadDefault = function()
        m.MercenariesFixes.Enable(true)
    end
}