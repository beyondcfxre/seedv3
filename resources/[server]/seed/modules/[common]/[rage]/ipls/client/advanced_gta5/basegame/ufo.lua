--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.UFO = {
    Hippie = {
        ipl = "ufo",
        Enable = function(state)
            m.EnableIpl(m.UFO.Hippie.ipl, state)
        end
    },
    Chiliad = {
        ipl = "ufo_eye",
        Enable = function(state)
            m.EnableIpl(m.UFO.Chiliad.ipl, state)
        end
    },
    Zancudo = {
        ipl = "ufo_lod",
        Enable = function(state)
            m.EnableIpl(m.UFO.Zancudo.ipl, state)
        end
    }
}
