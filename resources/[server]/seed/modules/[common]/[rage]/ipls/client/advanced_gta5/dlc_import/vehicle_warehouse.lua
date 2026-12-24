--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.ImportVehicleWarehouse = {
    Upper = {
        interiorId = 252673,
        Ipl = {
            Interior = {
                ipl = "imp_impexp_interior_placement_interior_1_impexp_intwaremed_milo_",
                Load = function() m.EnableIpl(m.ImportVehicleWarehouse.Upper.Ipl.Interior.ipl, true) end,
                Remove = function() m.EnableIpl(m.ImportVehicleWarehouse.Upper.Ipl.Interior.ipl, false) end
            },
        },
        Style = {
            basic = "basic_style_set", branded = "branded_style_set", urban = "urban_style_set",
            Set = function(style, refresh)
                m.ImportVehicleWarehouse.Upper.Style.Clear(false)
                m.SetIplPropState(m.ImportVehicleWarehouse.Upper.interiorId, style, true, refresh)
            end,
            Clear = function(refresh)
                m.SetIplPropState(m.ImportVehicleWarehouse.Upper.interiorId, {m.ImportVehicleWarehouse.Upper.Style.basic, m.ImportVehicleWarehouse.Upper.Style.branded, m.ImportVehicleWarehouse.Upper.Style.urban}, false, refresh)
            end
        },
        Details = {
            floorHatch = "car_floor_hatch",
            doorBlocker = "door_blocker",
            Enable = function(details, state, refresh)
                m.SetIplPropState(m.ImportVehicleWarehouse.Upper.interiorId, details, state, refresh)
            end
        },
    },
    Lower = {
        interiorId = 253185,
        Ipl = {
            Interior = {
                ipl = "imp_impexp_interior_placement_interior_3_impexp_int_02_milo_",
                Load = function() m.EnableIpl(m.ImportVehicleWarehouse.Lower.Ipl.Interior.ipl, true) end,
                Remove = function() m.EnableIpl(m.ImportVehicleWarehouse.Lower.Ipl.Interior.ipl, false) end
            },
        },
        Details = {
            Pumps = {
                pump1 = "pump_01", pump2 = "pump_02", pump3 = "pump_03", pump4 = "pump_04", pump5 = "pump_05", pump6 = "pump_06", pump7 = "pump_07", pump8 = "pump_08",
            },
            Enable = function(details, state, refresh)
                m.SetIplPropState(m.ImportVehicleWarehouse.Lower.interiorId, details, state, refresh)
            end,
            Clear = function(refresh)
                local lowerDetails = m.ImportVehicleWarehouse.Lower.Details
                m.SetIplPropState(m.ImportVehicleWarehouse.Lower.interiorId, {
                    lowerDetails.Pumps.pump1,
                    lowerDetails.Pumps.pump2,
                    lowerDetails.Pumps.pump3,
                    lowerDetails.Pumps.pump4,
                    lowerDetails.Pumps.pump5,
                    lowerDetails.Pumps.pump6,
                    lowerDetails.Pumps.pump7,
                    lowerDetails.Pumps.pump8
                }, false, refresh)
            end
        },
    },

    LoadDefault = function()
        m.ImportVehicleWarehouse.Upper.Ipl.Interior.Load()
        m.ImportVehicleWarehouse.Upper.Style.Set(m.ImportVehicleWarehouse.Upper.Style.basic)
        m.ImportVehicleWarehouse.Upper.Details.Enable(m.ImportVehicleWarehouse.Upper.Details.floorHatch, true)
        m.ImportVehicleWarehouse.Upper.Details.Enable(m.ImportVehicleWarehouse.Upper.Details.doorBlocker, false)
        RefreshInterior(m.ImportVehicleWarehouse.Upper.interiorId)

        m.ImportVehicleWarehouse.Lower.Ipl.Interior.Load()
        local lowerDetails = m.ImportVehicleWarehouse.Lower.Details
        lowerDetails.Enable(lowerDetails.Pumps.pump1, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump2, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump3, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump4, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump5, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump6, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump7, true)
        lowerDetails.Enable(lowerDetails.Pumps.pump8, true)
        RefreshInterior(m.ImportVehicleWarehouse.Lower.interiorId)
    end
}
