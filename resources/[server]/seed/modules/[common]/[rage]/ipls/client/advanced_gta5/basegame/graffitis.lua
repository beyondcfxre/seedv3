--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Graffitis = {
    ipl = {
        "ch3_rd2_bishopschickengraffiti",
        "cs5_04_mazebillboardgraffiti",
        "cs5_roads_ronoilgraffiti"
    },
    Enable = function(state) m.EnableIpl(m.Graffitis.ipl, state) end
}
