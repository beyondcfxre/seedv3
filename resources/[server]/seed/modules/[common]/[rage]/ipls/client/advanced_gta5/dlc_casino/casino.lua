--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DiamondCasino = {
    Ipl = {
        Building = {
            ipl = {
                "hei_dlc_windows_casino",
                "hei_dlc_casino_aircon",
                "vw_dlc_casino_door",
                "hei_dlc_casino_door"
            },
            Load = function() m.EnableIpl(m.DiamondCasino.Ipl.Building.ipl, true) end,
            Remove = function() m.EnableIpl(m.DiamondCasino.Ipl.Building.ipl, false) end
        },
        Main = {
            ipl = "vw_casino_main",
            Load = function() m.EnableIpl(m.DiamondCasino.Ipl.Main.ipl, true) end,
            Remove = function() m.EnableIpl(m.DiamondCasino.Ipl.Main.ipl, false) end
        },
        Garage = {
            ipl = "vw_casino_garage",
            Load = function() m.EnableIpl(m.DiamondCasino.Ipl.Garage.ipl, true) end,
            Remove = function() m.EnableIpl(m.DiamondCasino.Ipl.Garage.ipl, false) end
        },
        Carpark = {
            ipl = "vw_casino_carpark",
            Load = function() m.EnableIpl(m.DiamondCasino.Ipl.Carpark.ipl, true) end,
            Remove = function() m.EnableIpl(m.DiamondCasino.Ipl.Carpark.ipl, false) end
        }
    },

    LoadDefault = function()
        m.DiamondCasino.Ipl.Building.Load()
        m.DiamondCasino.Ipl.Main.Load()
        m.DiamondCasino.Ipl.Carpark.Load()
        m.DiamondCasino.Ipl.Garage.Load()
    end
}