--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.CriminalEnterpriseSimeonFix = {
    interiorId = 7170,

    Ipl = {
        Interior = {
            ipl = {
                'reh_simeonfix',
            }
        },

        Load = function()
            m.EnableIpl(m.CriminalEnterpriseSimeonFix.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.CriminalEnterpriseSimeonFix.Ipl.Interior.ipl, false)
        end
    },
    Entities = {
        Set = function(name, state)
            m.CriminalEnterpriseSimeonFix.Entities[name] = state
            m.CriminalEnterpriseSimeonFix.Entities.Clear()
            m.CriminalEnterpriseSimeonFix.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.CriminalEnterpriseSimeonFix.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.CriminalEnterpriseSimeonFix.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseSimeonFix.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.CriminalEnterpriseSimeonFix.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.CriminalEnterpriseSimeonFix.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.CriminalEnterpriseSimeonFix.Ipl.Load()
        m.CriminalEnterpriseSimeonFix.Entities.Load()

        RefreshInterior(m.CriminalEnterpriseSimeonFix.interiorId)
    end
}
