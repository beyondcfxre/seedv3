--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.CriminalEnterpriseWarehouse = {
    interiorId = 289793,

    Ipl = {
        Interior = {
            ipl = {
                'reh_int_placement_sum2_interior_1_dlc_int_04_sum2_milo_',
            }
        },

        Load = function()
            m.EnableIpl(m.CriminalEnterpriseWarehouse.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.CriminalEnterpriseWarehouse.Ipl.Interior.ipl, false)
        end
    },
    Entities = {
        entity_set_style_1 = true,
        entity_set_style_2 = false,
        entity_set_style_3 = false,
        entity_set_style_4 = false,
        entity_set_style_5 = false,

        Set = function(name, state)
            m.CriminalEnterpriseWarehouse.Entities[name] = state
            m.CriminalEnterpriseWarehouse.Entities.Clear()
            m.CriminalEnterpriseWarehouse.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.CriminalEnterpriseWarehouse.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.CriminalEnterpriseWarehouse.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseWarehouse.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.CriminalEnterpriseWarehouse.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseWarehouse.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.CriminalEnterpriseWarehouse.Ipl.Load()
        m.CriminalEnterpriseWarehouse.Entities.Load()

        RefreshInterior(m.CriminalEnterpriseWarehouse.interiorId)
    end
}
