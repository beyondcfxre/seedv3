--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzMuseum = {
    Ipl = {
        ipl = {
            "m26_1_mp2026_01_additions_exterior",
            "m26_1_mp2026_01_additions_exterior_cctv"
        },

        Load = function()
            m.EnableIpl(m.KortzMuseum.Ipl.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.KortzMuseum.Ipl.ipl, false)
        end
    },

    Gates = {
        up = "m26_1_mp2026_01_additions_kortz_lowerbarriers_up",
        down = "m26_1_mp2026_01_additions_kortz_lowerbarriers",

        Set = function(state)
            m.KortzMuseum.Gates.Clear()

            m.EnableIpl(state, true)
        end,
        Clear = function()
            m.EnableIpl({
                m.KortzMuseum.Gates.up,
                m.KortzMuseum.Gates.down
            }, false)
        end
    },

    Maintenance = {
        maintenance = "m26_1_mp2026_01_additions_exterior_maintenance",

        Enable = function(state)
            m.EnableIpl(m.KortzMuseum.Maintenance.maintenance, state)
        end
    },

    LoadDefault = function()
        m.KortzMuseum.Ipl.Load()
        m.KortzMuseum.Gates.Set(m.KortzMuseum.Gates.up)
    end
}