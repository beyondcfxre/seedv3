--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzBasement = {
    interiorId = 306177,

    Cabinets = {
        cabinets = "set_lock_box",

        Enable = function(state, refresh)
            m.SetIplPropState(m.KortzBasement.interiorId, m.KortzBasement.Cabinets.cabinets, state, refresh)
        end
    },

    Station = {
        locked = "set_station_1",
        unlocked = "set_station_2",

        Set = function(station, refresh)
            m.KortzBasement.Station.Clear(refresh)

            m.SetIplPropState(m.KortzBasement.interiorId, station, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.KortzBasement.interiorId, {
                m.KortzBasement.Station.locked,
                m.KortzBasement.Station.unlocked
            }, false, refresh)
        end
    },


    Details = {
        computer = "set_code_computer",
        keypads = "set_keypads_basement",
        cameras = "set_cameras_03",
        switches = "set_lazer_switches",
        painting = "collision_8p4piob",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.KortzBasement.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.KortzBasement.Cabinets.Enable(true, false)
        m.KortzBasement.Station.Set(m.KortzBasement.Station.unlocked, false)

        m.KortzBasement.Details.Enable(m.KortzBasement.Details.computer, true, false)
        m.KortzBasement.Details.Enable(m.KortzBasement.Details.keypads, true, false)
        m.KortzBasement.Details.Enable(m.KortzBasement.Details.cameras, true, false)
        m.KortzBasement.Details.Enable(m.KortzBasement.Details.switches, true, false)
        m.KortzBasement.Details.Enable(m.KortzBasement.Details.painting, true, false)

        RefreshInterior(m.KortzBasement.interiorId)
    end
}