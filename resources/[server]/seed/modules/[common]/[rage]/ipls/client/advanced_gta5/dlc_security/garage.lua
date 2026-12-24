--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MpSecurityGarage = {
    interiorId = 286721,

    Ipl = {
        Interior = {
            ipl = {
                'sf_int_placement_sec_interior_2_dlc_garage_sec_milo_'
            }
        },

        Load = function()
            m.EnableIpl(m.MpSecurityGarage.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.MpSecurityGarage.Ipl.Interior.ipl, false)
        end
    },
    Entities = {
        Entity_Set_Workshop_Wall = false,
        Entity_Set_Wallpaper_01 = false,
        Entity_Set_Wallpaper_02  = false,
        Entity_Set_Wallpaper_03 = false,
        Entity_Set_Wallpaper_04 = false,
        Entity_Set_Wallpaper_05 = false,
        Entity_Set_Wallpaper_06 = false,
        Entity_Set_Wallpaper_07 = true,
        Entity_Set_Wallpaper_08 = false,
        Entity_Set_Wallpaper_09 = false,
        Entity_Set_Art_1 = false,
        Entity_Set_Art_2 = false,
        Entity_Set_Art_3 = false,
        Entity_Set_Art_1_NoMod = false,
        Entity_Set_Art_2_NoMod = false,
        Entity_Set_Art_3_NoMod = false,
        entity_set_tints = true,
        Entity_Set_Workshop_Lights = true,

        Set = function(name, state)
            m.MpSecurityGarage.Entities[name] = state
            m.MpSecurityGarage.Entities.Clear()
            m.MpSecurityGarage.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.MpSecurityGarage.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.MpSecurityGarage.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.MpSecurityGarage.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.MpSecurityGarage.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.MpSecurityGarage.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.MpSecurityGarage.Ipl.Load()
        m.MpSecurityGarage.Entities.Load()

        RefreshInterior(m.MpSecurityGarage.interiorId)
    end
}
