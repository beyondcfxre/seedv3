--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DrugWarsLab = {
    interiorId = 290305,

    Details = {
        products = {
            "set_product_01",
            "set_product_02",
            "set_product_03",
            "set_product_04",
            "set_product_05"
        },
        supplies = {
            "set_supplies_01",
            "set_supplies_02",
            "set_supplies_03",
            "set_supplies_04",
            "set_supplies_05",
        },
        equipment = "set_equipment_upgrade",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.DrugWarsLab.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.DrugWarsLab.Details.Enable(m.DrugWarsLab.Details.products, true, false)
        m.DrugWarsLab.Details.Enable(m.DrugWarsLab.Details.supplies, true, false)
        m.DrugWarsLab.Details.Enable(m.DrugWarsLab.Details.equipment, true, false)

        RefreshInterior(m.DrugWarsLab.interiorId)
    end
}