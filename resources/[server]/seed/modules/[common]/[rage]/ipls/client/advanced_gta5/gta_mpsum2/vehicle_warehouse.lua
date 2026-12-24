--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.CriminalEnterpriseVehicleWarehouse = {
    interiorId = 289537,

    Ipl = {
        Interior = {
            ipl = {
                'reh_int_placement_sum2_interior_0_dlc_int_03_sum2_milo_',
            }
        },

        Load = function()
            m.EnableIpl(m.CriminalEnterpriseVehicleWarehouse.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.CriminalEnterpriseVehicleWarehouse.Ipl.Interior.ipl, false)
        end
    },
    Entities = {
        entity_set_office = true,
        entity_set_light_option_1 = true,
        entity_set_light_option_2 = false,
        entity_set_light_option_3 = false,
        entity_set_tint_options = true,

        Set = function(name, state)
            m.CriminalEnterpriseVehicleWarehouse.Entities[name] = state
            m.CriminalEnterpriseVehicleWarehouse.Entities.Clear()
            m.CriminalEnterpriseVehicleWarehouse.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.CriminalEnterpriseVehicleWarehouse.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.CriminalEnterpriseVehicleWarehouse.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseVehicleWarehouse.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.CriminalEnterpriseVehicleWarehouse.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseVehicleWarehouse.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.CriminalEnterpriseVehicleWarehouse.Ipl.Load()
        m.CriminalEnterpriseVehicleWarehouse.Entities.Load()

        RefreshInterior(m.CriminalEnterpriseVehicleWarehouse.interiorId)
    end
}
