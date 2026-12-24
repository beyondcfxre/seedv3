--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ChopShopCartelGarage = {
    interiorId = 293633,

    Entities = {
        entities = "mp2023_02_dlc_int_6_cb",

        Enable = function(state, refresh)
            m.SetIplPropState(m.ChopShopCartelGarage.interiorId, m.ChopShopCartelGarage.Entities.entities, state, refresh)
        end
    },

    LoadDefault = function()
        m.ChopShopCartelGarage.Entities.Enable(true, false)

        RefreshInterior(m.ChopShopCartelGarage.interiorId)
    end
}