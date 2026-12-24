--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.TunerMethLab = {
    interiorId = 284673,

    Entities = {
        tintable_walls = true,

        Set = function(name, state)
            m.TunerMethLab.Entities[name] = state
            m.TunerMethLab.Entities.Clear()
            m.TunerMethLab.Entities.Load()
        end,
        Load = function()
            for entity, state in pairs(m.TunerMethLab.Entities) do
                if type(entity) == 'string' and state then
                    ActivateInteriorEntitySet(m.TunerMethLab.interiorId, entity)
                elseif type(entity) == 'string' and not state then
                    DeactivateInteriorEntitySet(m.TunerMethLab.interiorId, entity)
                end
            end
        end,
        Clear = function()
            for entity in pairs(m.TunerMethLab.Entities) do
                if type(entity) == 'string' then
                    DeactivateInteriorEntitySet(m.TunerMethLab.interiorId, entity)
                end
            end
        end
    },

    LoadDefault = function()
        m.TunerMethLab.Entities.Load()

        SetInteriorEntitySetColor(m.TunerMethLab.interiorId, 'tintable_walls', 3)
        RefreshInterior(m.TunerMethLab.interiorId)
    end
}