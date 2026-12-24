--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Simeon = {
    interiorId = 7170,
    Ipl = {
        Interior = {
            ipl = {"shr_int"},
            Load = function() m.EnableIpl(m.Simeon.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.Simeon.Ipl.Interior.ipl, false) end
        },
    },
    Style = {
        normal = "csr_beforeMission", noGlass = "csr_inMission", destroyed = "csr_afterMissionA", fixed = "csr_afterMissionB",
        Set = function(style, refresh)
            m.Simeon.Style.Clear(false)
            m.SetIplPropState(m.Simeon.interiorId, style, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Simeon.interiorId, {m.Simeon.Style.normal, m.Simeon.Style.noGlass, m.Simeon.Style.destroyed, m.Simeon.Style.fixed}, false, refresh) end
    },
    Shutter = {
        none = "", opened = "shutter_open", closed = "shutter_closed",
        Set = function(shutter, refresh)
            m.Simeon.Shutter.Clear(false)
            if shutter ~= "" then
                m.SetIplPropState(m.Simeon.interiorId, shutter, true, refresh)
            else
                if refresh then RefreshInterior(m.Simeon.interiorId) end
            end
        end,
        Clear = function(refresh) m.SetIplPropState(m.Simeon.interiorId, {m.Simeon.Shutter.opened, m.Simeon.Shutter.closed}, false, refresh) end
    },

    LoadDefault = function()
        m.Simeon.Ipl.Interior.Load()
        m.Simeon.Style.Set(m.Simeon.Style.normal)
        m.Simeon.Shutter.Set(m.Simeon.Shutter.opened)
        RefreshInterior(m.Simeon.interiorId)
    end
}
