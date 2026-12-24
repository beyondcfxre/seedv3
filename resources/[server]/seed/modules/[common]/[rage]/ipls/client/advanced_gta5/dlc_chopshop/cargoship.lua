--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ChopShopCargoShip = {
    Ipl = {
        ipl = {
            "m23_2_cargoship",
            "m23_2_cargoship_bridge"
        },

        Load = function()
            m.EnableIpl(m.ChopShopCargoShip.Ipl.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.ChopShopCargoShip.Ipl.ipl, false)
        end
    },

    LoadDefault = function()
        m.ChopShopCargoShip.Ipl.Load()
    end
}
