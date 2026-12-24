--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzLoadingBay = {
    interiorId = 305409,

    Truck = {
        truck = "set_mule_cargo",

        Enable = function(state, refresh)
            m.SetIplPropState(m.KortzLoadingBay.interiorId, m.KortzLoadingBay.Truck.truck, state, refresh)
        end
    },

    Details = {
        keypad = "set_keypads_loading_bay",
        camera = "set_cameras_04",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.KortzLoadingBay.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.KortzLoadingBay.Truck.Enable(true, false)

        m.KortzLoadingBay.Details.Enable(m.KortzLoadingBay.Details.keypad, true, false)
        m.KortzLoadingBay.Details.Enable(m.KortzLoadingBay.Details.camera, true, false)

        RefreshInterior(m.KortzLoadingBay.interiorId)
    end
}