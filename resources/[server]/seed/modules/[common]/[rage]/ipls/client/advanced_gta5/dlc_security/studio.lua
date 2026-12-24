--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MpSecurityStudio = {
    interiorId = 286977,

    Ipl = {
        Interior = {
            ipl = {
                'sf_int_placement_sec_interior_1_dlc_studio_sec_milo_ '
            }
        },

        Load = function()
            m.EnableIpl(m.MpSecurityStudio.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.MpSecurityStudio.Ipl.Interior.ipl, false)
        end,
    },
    Entities = {
        Entity_Set_FIX_STU_EXT_P3A1 = false,
        Entity_Set_FIX_TRIP1_INT_P2 = false,
        Entity_Set_FIX_STU_EXT_P1 = false,
        Entity_Set_Fire = true,
        entity_set_default = true,

        Set = function(name, state)
            m.MpSecurityStudio.Entities[name] = state
            m.MpSecurityStudio.Entities.Clear()
            m.MpSecurityStudio.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.MpSecurityStudio.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.MpSecurityStudio.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.MpSecurityStudio.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.MpSecurityStudio.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.MpSecurityStudio.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.MpSecurityStudio.Ipl.Load()
        m.MpSecurityStudio.Entities.Load()

        RefreshInterior(m.MpSecurityStudio.interiorId)
    end
}
